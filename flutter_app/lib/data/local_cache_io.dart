import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'secret_box.dart';

/// 本地持久化缓存（零第三方依赖，支持平台原生凭证加密与旧版明文平滑迁移）：
/// - Android：存入应用私有 filesDir，敏感凭证经 AndroidKeyStore (AES-256-GCM) 加密；
/// - Windows：存入 %LOCALAPPDATA%\MistPort，敏感凭证经系统 DPAPI 绑定当前用户加密；
/// - macOS/Linux：存入 $HOME/.local/share/mistport。
class LocalCache {
  LocalCache({
    SecretBox? secretBox,
    this.overrideFile,
  }) : _secretBox = secretBox ?? PlatformSecretBox();

  static const _channel = MethodChannel('mistport/native');
  final SecretBox _secretBox;
  final File? overrideFile;
  String? _cachedAndroidDir;

  Future<File> _file() async {
    if (overrideFile != null) return overrideFile!;
    Directory base;
    if (Platform.isWindows) {
      final appData = Platform.environment['LOCALAPPDATA'] ??
          Platform.environment['USERPROFILE'] ??
          Directory.systemTemp.path;
      base = Directory('$appData\\MistPort');
    } else if (Platform.isAndroid) {
      final dir = await _resolveAndroidFilesDir();
      base = Directory('$dir${Platform.pathSeparator}mistport');
    } else {
      final home = Platform.environment['HOME'];
      base = home != null && home.isNotEmpty
          ? Directory('$home/.local/share/mistport')
          : Directory('${Directory.systemTemp.path}${Platform.pathSeparator}mistport');
    }
    return File('${base.path}${Platform.pathSeparator}cache_v1.json');
  }

  Future<String> _resolveAndroidFilesDir() async {
    if (_cachedAndroidDir != null) return _cachedAndroidDir!;
    try {
      final path = await _channel.invokeMethod<String>('getFilesDir');
      if (path != null && path.isNotEmpty) {
        _cachedAndroidDir = path;
        return path;
      }
    } catch (_) {
      // 单元测试或无原生通道时优雅回退
    }
    return Directory.systemTemp.path;
  }

  Future<Map<String, dynamic>> read() async {
    try {
      final f = await _file();
      if (!await f.exists()) return {};
      final raw = await f.readAsString();
      final decoded = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      var needsMigration = false;

      Future<String> decodeSecret(dynamic rawVal) async {
        final s = (rawVal ?? '').toString();
        if (s.isEmpty) return '';
        if (!SecretBox.isProtected(s)) {
          // 检测到旧版明文凭证：兼容读出并标记迁移，稍后原地加密覆写
          needsMigration = true;
          return s;
        }
        final plain = await _secretBox.unprotect(s);
        // 解密失败（如换机拷贝或 Keystore 重置）时安全降级为空，不崩溃
        return plain ?? '';
      }

      if (decoded.containsKey('session_token')) {
        decoded['session_token'] = await decodeSecret(decoded['session_token']);
      }
      if (decoded.containsKey('active_uuid')) {
        decoded['active_uuid'] = await decodeSecret(decoded['active_uuid']);
      }
      final rawAccs = decoded['saved_accounts'];
      if (rawAccs is List) {
        final migratedAccs = <dynamic>[];
        for (final item in rawAccs) {
          if (item is Map) {
            final map = Map<String, dynamic>.from(item);
            if (map.containsKey('apiToken')) {
              map['apiToken'] = await decodeSecret(map['apiToken']);
            }
            migratedAccs.add(map);
          }
        }
        decoded['saved_accounts'] = migratedAccs;
      }

      if (needsMigration) {
        // 静默把旧版明文 cache_v1.json 原地升级为加密版本
        await write(decoded);
      }
      return decoded;
    } catch (_) {
      return {};
    }
  }

  /// 最近一次写入时是否发生平台加密失败（用于诊断或上层弱提示，绝不静默降级写明文）。
  bool lastWriteHadEncryptFailure = false;

  Future<void> write(Map<String, dynamic> data) async {
    try {
      final f = await _file();
      Map<String, dynamic> previousRaw = const {};
      if (await f.exists()) {
        try {
          previousRaw = Map<String, dynamic>.from(
            jsonDecode(await f.readAsString()) as Map,
          );
        } catch (_) {}
      }

      final prevAccTokens = <String, String>{};
      final prevAccList = previousRaw['saved_accounts'];
      if (prevAccList is List) {
        for (final item in prevAccList) {
          if (item is Map) {
            final id = (item['accountId'] ?? '').toString();
            final tok = (item['apiToken'] ?? '').toString();
            if (id.isNotEmpty && SecretBox.isProtected(tok)) {
              prevAccTokens[id] = tok;
            }
          }
        }
      }

      lastWriteHadEncryptFailure = false;
      final payload = Map<String, dynamic>.from(data);

      Future<String> encodeSecret(dynamic rawVal, {String? fallbackCipher}) async {
        final s = (rawVal ?? '').toString();
        if (s.isEmpty) return '';
        final encrypted = await _secretBox.protect(s);
        if (encrypted != null) return encrypted;
        // 加密失败绝不静默回退明文落盘：优先保留原磁盘密文，否则留空
        lastWriteHadEncryptFailure = true;
        if (fallbackCipher != null && SecretBox.isProtected(fallbackCipher)) {
          return fallbackCipher;
        }
        return '';
      }

      if (payload.containsKey('session_token')) {
        final prev = (previousRaw['session_token'] ?? '').toString();
        payload['session_token'] = await encodeSecret(
          payload['session_token'],
          fallbackCipher: prev,
        );
      }
      if (payload.containsKey('active_uuid')) {
        final prev = (previousRaw['active_uuid'] ?? '').toString();
        payload['active_uuid'] = await encodeSecret(
          payload['active_uuid'],
          fallbackCipher: prev,
        );
      }
      final rawAccs = payload['saved_accounts'];
      if (rawAccs is List) {
        final securedAccs = <dynamic>[];
        for (final item in rawAccs) {
          if (item is Map) {
            final map = Map<String, dynamic>.from(item);
            final accId = (map['accountId'] ?? '').toString();
            if (map.containsKey('apiToken')) {
              map['apiToken'] = await encodeSecret(
                map['apiToken'],
                fallbackCipher: prevAccTokens[accId],
              );
            }
            securedAccs.add(map);
          }
        }
        payload['saved_accounts'] = securedAccs;
      }

      await f.parent.create(recursive: true);
      await f.writeAsString(jsonEncode(payload));
    } catch (_) {}
  }
}

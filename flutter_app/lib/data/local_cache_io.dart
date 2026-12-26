import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

/// 极简本地持久化缓存（零第三方依赖，持久化保存 session_token 与上次云端精选节点兜底）。
/// - Android：通过原生 mistport/native MethodChannel 存入应用私有 filesDir，系统清缓存不丢失；
/// - Windows：存入 %LOCALAPPDATA%\MistPort；
/// - macOS/Linux：存入 $HOME/.local/share/mistport。
class LocalCache {
  static const _channel = MethodChannel('mistport/native');
  String? _cachedAndroidDir;

  Future<File> _file() async {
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
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  Future<void> write(Map<String, dynamic> data) async {
    try {
      final f = await _file();
      await f.parent.create(recursive: true);
      await f.writeAsString(jsonEncode(data));
    } catch (_) {}
  }
}

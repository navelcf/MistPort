import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:flutter/services.dart';

/// 敏感凭证加解密抽象接口（便于在纯 Dart 单测中注入可控实现）。
abstract class SecretBox {
  static const prefix = 'enc:v1:';

  static bool isProtected(String value) => value.startsWith(prefix);

  /// 将明文加密为带 `enc:v1:` 前缀的密文串；若返回 null 表示当前平台无法加密。
  Future<String?> protect(String plaintext);

  /// 解密 `enc:v1:` 密文；非密文直接原样返回（用于兼容旧版明文迁移）；
  /// 解密失败返回 null，由调用方安全降级（不崩溃）。
  Future<String?> unprotect(String stored);
}

final class _DataBlob extends Struct {
  @Uint32()
  external int cbData;

  external Pointer<Uint8> pbData;
}

typedef _LocalAllocNative = Pointer<Uint8> Function(Uint32 uFlags, IntPtr uBytes);
typedef _LocalAllocDart = Pointer<Uint8> Function(int uFlags, int uBytes);

typedef _LocalFreeNative = Pointer<Void> Function(Pointer<Void> hMem);
typedef _LocalFreeDart = Pointer<Void> Function(Pointer<Void> hMem);

typedef _CryptProtectDataNative = Int32 Function(
  Pointer<_DataBlob> pDataIn,
  Pointer<Void> szDataDescr,
  Pointer<Void> pOptionalEntropy,
  Pointer<Void> pvReserved,
  Pointer<Void> pPromptStruct,
  Uint32 dwFlags,
  Pointer<_DataBlob> pDataOut,
);
typedef _CryptProtectDataDart = int Function(
  Pointer<_DataBlob> pDataIn,
  Pointer<Void> szDataDescr,
  Pointer<Void> pOptionalEntropy,
  Pointer<Void> pvReserved,
  Pointer<Void> pPromptStruct,
  int dwFlags,
  Pointer<_DataBlob> pDataOut,
);

typedef _CryptUnprotectDataNative = Int32 Function(
  Pointer<_DataBlob> pDataIn,
  Pointer<Void> ppszDataDescr,
  Pointer<Void> pOptionalEntropy,
  Pointer<Void> pvReserved,
  Pointer<Void> pPromptStruct,
  Uint32 dwFlags,
  Pointer<_DataBlob> pDataOut,
);
typedef _CryptUnprotectDataDart = int Function(
  Pointer<_DataBlob> pDataIn,
  Pointer<Void> ppszDataDescr,
  Pointer<Void> pOptionalEntropy,
  Pointer<Void> pvReserved,
  Pointer<Void> pPromptStruct,
  int dwFlags,
  Pointer<_DataBlob> pDataOut,
);

const _lmemZeroInit = 0x0040;
const _cryptProtectUiForbidden = 0x01;

/// 平台原生凭证加密器（零第三方依赖）：
/// - Windows：通过 dart:ffi 调用系统 DPAPI（CryptProtectData / CryptUnprotectData），绑定当前登录用户；
/// - Android：通过 mistport/native MethodChannel 调用 AndroidKeyStore（AES-256-GCM）。
class PlatformSecretBox implements SecretBox {
  PlatformSecretBox({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('mistport/native');

  final MethodChannel _channel;

  @override
  Future<String?> protect(String plaintext) async {
    if (plaintext.isEmpty) return '';
    if (SecretBox.isProtected(plaintext)) return plaintext;
    try {
      if (Platform.isWindows) {
        final b64 = _dpapiProtect(plaintext);
        return b64 == null ? null : '${SecretBox.prefix}$b64';
      }
      if (Platform.isAndroid) {
        final b64 = await _channel.invokeMethod<String>(
          'protectSecret',
          {'plaintext': plaintext},
        );
        if (b64 != null && b64.isNotEmpty) {
          return '${SecretBox.prefix}$b64';
        }
        return null;
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  @override
  Future<String?> unprotect(String stored) async {
    if (stored.isEmpty) return '';
    if (!SecretBox.isProtected(stored)) return stored;
    final payload = stored.substring(SecretBox.prefix.length);
    if (payload.isEmpty) return null;
    try {
      if (Platform.isWindows) {
        return _dpapiUnprotect(payload);
      }
      if (Platform.isAndroid) {
        return await _channel.invokeMethod<String>(
          'unprotectSecret',
          {'ciphertext': payload},
        );
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  static String? _dpapiProtect(String plaintext) {
    final kernel32 = DynamicLibrary.open('kernel32.dll');
    final crypt32 = DynamicLibrary.open('crypt32.dll');
    final localAlloc =
        kernel32.lookupFunction<_LocalAllocNative, _LocalAllocDart>('LocalAlloc');
    final localFree =
        kernel32.lookupFunction<_LocalFreeNative, _LocalFreeDart>('LocalFree');
    final protectFn = crypt32
        .lookupFunction<_CryptProtectDataNative, _CryptProtectDataDart>(
      'CryptProtectData',
    );

    final rawBytes = utf8.encode(plaintext);
    final inBuf = localAlloc(_lmemZeroInit, rawBytes.length);
    final inBlob = localAlloc(_lmemZeroInit, sizeOf<_DataBlob>()).cast<_DataBlob>();
    final outBlob = localAlloc(_lmemZeroInit, sizeOf<_DataBlob>()).cast<_DataBlob>();
    try {
      if (inBuf == nullptr || inBlob == nullptr || outBlob == nullptr) {
        return null;
      }
      inBuf.asTypedList(rawBytes.length).setAll(0, rawBytes);
      inBlob.ref.cbData = rawBytes.length;
      inBlob.ref.pbData = inBuf;

      final ok = protectFn(
        inBlob,
        nullptr,
        nullptr,
        nullptr,
        nullptr,
        _cryptProtectUiForbidden,
        outBlob,
      );
      if (ok == 0 || outBlob.ref.pbData == nullptr || outBlob.ref.cbData <= 0) {
        return null;
      }
      final cipherBytes =
          List<int>.from(outBlob.ref.pbData.asTypedList(outBlob.ref.cbData));
      return base64Encode(cipherBytes);
    } finally {
      if (outBlob != nullptr && outBlob.ref.pbData != nullptr) {
        localFree(outBlob.ref.pbData.cast<Void>());
      }
      if (outBlob != nullptr) localFree(outBlob.cast<Void>());
      if (inBlob != nullptr) localFree(inBlob.cast<Void>());
      if (inBuf != nullptr) localFree(inBuf.cast<Void>());
    }
  }

  static String? _dpapiUnprotect(String b64) {
    final cipherBytes = base64Decode(b64);
    if (cipherBytes.isEmpty) return null;

    final kernel32 = DynamicLibrary.open('kernel32.dll');
    final crypt32 = DynamicLibrary.open('crypt32.dll');
    final localAlloc =
        kernel32.lookupFunction<_LocalAllocNative, _LocalAllocDart>('LocalAlloc');
    final localFree =
        kernel32.lookupFunction<_LocalFreeNative, _LocalFreeDart>('LocalFree');
    final unprotectFn = crypt32
        .lookupFunction<_CryptUnprotectDataNative, _CryptUnprotectDataDart>(
      'CryptUnprotectData',
    );

    final inBuf = localAlloc(_lmemZeroInit, cipherBytes.length);
    final inBlob = localAlloc(_lmemZeroInit, sizeOf<_DataBlob>()).cast<_DataBlob>();
    final outBlob = localAlloc(_lmemZeroInit, sizeOf<_DataBlob>()).cast<_DataBlob>();
    try {
      if (inBuf == nullptr || inBlob == nullptr || outBlob == nullptr) {
        return null;
      }
      inBuf.asTypedList(cipherBytes.length).setAll(0, cipherBytes);
      inBlob.ref.cbData = cipherBytes.length;
      inBlob.ref.pbData = inBuf;

      final ok = unprotectFn(
        inBlob,
        nullptr,
        nullptr,
        nullptr,
        nullptr,
        _cryptProtectUiForbidden,
        outBlob,
      );
      if (ok == 0 || outBlob.ref.pbData == nullptr) {
        return null;
      }
      final plainBytes =
          List<int>.from(outBlob.ref.pbData.asTypedList(outBlob.ref.cbData));
      return utf8.decode(plainBytes);
    } finally {
      if (outBlob != nullptr && outBlob.ref.pbData != nullptr) {
        localFree(outBlob.ref.pbData.cast<Void>());
      }
      if (outBlob != nullptr) localFree(outBlob.cast<Void>());
      if (inBlob != nullptr) localFree(inBlob.cast<Void>());
      if (inBuf != nullptr) localFree(inBuf.cast<Void>());
    }
  }
}

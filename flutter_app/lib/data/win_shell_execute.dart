import 'dart:ffi';
import 'dart:io';

typedef _LocalAllocNative = Pointer<Uint16> Function(Uint32 uFlags, IntPtr uBytes);
typedef _LocalAllocDart = Pointer<Uint16> Function(int uFlags, int uBytes);

typedef _LocalFreeNative = Pointer<Void> Function(Pointer<Void> hMem);
typedef _LocalFreeDart = Pointer<Void> Function(Pointer<Void> hMem);

typedef _ShellExecuteWNative = IntPtr Function(
  IntPtr hwnd,
  Pointer<Uint16> lpOperation,
  Pointer<Uint16> lpFile,
  Pointer<Uint16> lpParameters,
  Pointer<Uint16> lpDirectory,
  Int32 nShowCmd,
);
typedef _ShellExecuteWDart = int Function(
  int hwnd,
  Pointer<Uint16> lpOperation,
  Pointer<Uint16> lpFile,
  Pointer<Uint16> lpParameters,
  Pointer<Uint16> lpDirectory,
  int nShowCmd,
);

const _lmemZeroInit = 0x0040;
const _swShowNormal = 1;

/// 通过 Win32 原生 ShellExecuteW 直接拉起默认浏览器或已注册的 URL Scheme，
/// 彻底绕过 cmd.exe（消除 `&` 截断与命令注入风险，且不依赖第三方 FFI 包）。
bool shellExecuteOpen(String target) {
  if (!Platform.isWindows || target.isEmpty) return false;
  try {
    final kernel32 = DynamicLibrary.open('kernel32.dll');
    final shell32 = DynamicLibrary.open('shell32.dll');
    final localAlloc =
        kernel32.lookupFunction<_LocalAllocNative, _LocalAllocDart>('LocalAlloc');
    final localFree =
        kernel32.lookupFunction<_LocalFreeNative, _LocalFreeDart>('LocalFree');
    final shellExecuteW =
        shell32.lookupFunction<_ShellExecuteWNative, _ShellExecuteWDart>('ShellExecuteW');

    Pointer<Uint16> toUtf16(String s) {
      final units = s.codeUnits;
      final ptr = localAlloc(_lmemZeroInit, (units.length + 1) * 2);
      if (ptr == nullptr) {
        throw StateError('LocalAlloc failed');
      }
      final list = ptr.asTypedList(units.length + 1);
      for (var i = 0; i < units.length; i++) {
        list[i] = units[i];
      }
      list[units.length] = 0;
      return ptr;
    }

    final opPtr = toUtf16('open');
    final filePtr = toUtf16(target);
    try {
      final res = shellExecuteW(0, opPtr, filePtr, nullptr, nullptr, _swShowNormal);
      return res > 32;
    } finally {
      localFree(opPtr.cast<Void>());
      localFree(filePtr.cast<Void>());
    }
  } catch (_) {
    return false;
  }
}

import 'dart:io';

import 'package:flutter/services.dart';

const _channel = MethodChannel('mistport/native');

/// 原生端打开外部链接（Android 走 MainActivity 的 openUri；
/// Windows 用系统默认浏览器；无法直接拉起时优雅回落复制到剪贴板）。
Future<bool> openExternalUrl(String url) async {
  try {
    if (Platform.isAndroid) {
      // Android 应用进程不能直接执行 `am` 命令，必须经原生通道 startActivity。
      final opened = await _channel.invokeMethod<bool>('openUri', {'uri': url});
      if (opened == true) return true;
    }
    if (Platform.isWindows) {
      await Process.run('cmd', ['/c', 'start', '', url]);
      return true;
    }
  } catch (_) {}
  await Clipboard.setData(ClipboardData(text: url));
  return false;
}

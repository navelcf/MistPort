import 'dart:io';

import 'package:flutter/services.dart';

import 'url_validator.dart';
import 'win_shell_execute.dart';

const _channel = MethodChannel('mistport/native');

/// 原生端打开外部链接：
/// - 先按白名单校验仅允许安全 HTTPS URL（含可选 [allowedHosts] 域名白名单）；
/// - Android 走 MainActivity 的 openUri；
/// - Windows 走 Win32 ShellExecuteW（彻底绕过 cmd.exe，防命令注入）；
/// - 校验不通过或无法拉起时优雅回退复制到剪贴板。
Future<bool> openExternalUrl(String url, {Set<String>? allowedHosts}) async {
  final trimmed = url.trim();
  if (!isSafeExternalWebUrl(trimmed, allowedHosts: allowedHosts)) {
    await Clipboard.setData(ClipboardData(text: trimmed));
    return false;
  }
  try {
    if (Platform.isAndroid) {
      final opened =
          await _channel.invokeMethod<bool>('openUri', {'uri': trimmed});
      if (opened == true) return true;
    } else if (Platform.isWindows) {
      if (shellExecuteOpen(trimmed)) return true;
    } else if (Platform.isMacOS) {
      final res = await Process.run('open', [trimmed]);
      if (res.exitCode == 0) return true;
    } else if (Platform.isLinux) {
      final res = await Process.run('xdg-open', [trimmed]);
      if (res.exitCode == 0) return true;
    }
  } catch (_) {}
  await Clipboard.setData(ClipboardData(text: trimmed));
  return false;
}

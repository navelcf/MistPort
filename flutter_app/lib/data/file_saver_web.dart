import 'package:flutter/services.dart';

Future<String> saveTextFile(String fileName, String content) async {
  await Clipboard.setData(ClipboardData(text: content));
  return 'Web 预览模式已自动复制到剪贴板（APK 安装后将直接写入手机 Download/$fileName）';
}

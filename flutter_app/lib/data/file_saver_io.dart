import 'dart:io';

import 'package:flutter/services.dart';

const _channel = MethodChannel('mistport/native');

Future<String> saveTextFile(String fileName, String content) async {
  if (Platform.isAndroid) {
    try {
      final saved = await _channel.invokeMethod<String>('saveToDownloads', {
        'fileName': fileName,
        'content': content,
      });
      if (saved != null && saved.isNotEmpty) {
        return saved;
      }
    } catch (_) {
      // 单元测试或无原生通道时优雅回退
    }
  }

  Directory targetDir;
  if (Platform.isWindows) {
    final home = Platform.environment['USERPROFILE'] ?? '.';
    targetDir = Directory('$home\\Downloads');
  } else if (Platform.isAndroid) {
    targetDir = Directory('/storage/emulated/0/Download');
  } else {
    targetDir = Directory.systemTemp;
  }
  if (!await targetDir.exists()) {
    targetDir = Directory.systemTemp;
  }

  final file = File('${targetDir.path}${Platform.pathSeparator}$fileName');
  await file.writeAsString(content);
  return file.path;
}

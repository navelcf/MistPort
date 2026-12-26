import 'dart:io';

Future<String> saveTextFile(String fileName, String content) async {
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

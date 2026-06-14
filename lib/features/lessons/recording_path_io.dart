import 'dart:io';

String createRecordingPath() {
  final timestamp = DateTime.now().millisecondsSinceEpoch;
  return '${Directory.systemTemp.path}${Platform.pathSeparator}voice_$timestamp.m4a';
}

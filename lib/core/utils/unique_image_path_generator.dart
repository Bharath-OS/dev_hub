import 'dart:io';

String generateMediaPath({required String filePath}) {
  final filename = filePath.split(Platform.pathSeparator).last.split('.').first;
  final ext = filePath.split(Platform.pathSeparator).last.split('.').last;
  return "$filename-${DateTime.now().millisecondsSinceEpoch}.$ext";
}
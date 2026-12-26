/// Cross-platform path helpers without `dart:io`.
String basenameFromPath(String filePath) {
  final normalized = filePath.replaceAll('\\', '/');
  final name = normalized.split('/').last;
  return name;
}

String generateMediaPath({required String filePath}) {
  final name = basenameFromPath(filePath);
  final dot = name.lastIndexOf('.');
  final filename = dot <= 0 ? name : name.substring(0, dot);
  final ext = dot <= 0 ? '' : name.substring(dot + 1);
  return ext.isEmpty
      ? '$filename-${DateTime.now().millisecondsSinceEpoch}'
      : '$filename-${DateTime.now().millisecondsSinceEpoch}.$ext';
}

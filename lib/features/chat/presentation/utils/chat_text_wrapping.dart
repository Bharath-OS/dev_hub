/// Inserts zero-width spaces so long unbroken tokens (URLs, paths) wrap
/// inside chat bubble max-width constraints instead of clipping the viewport.
String breakLongChatTokens(String input, {int chunkSize = 24}) {
  if (input.isEmpty || chunkSize < 4) return input;
  final buffer = StringBuffer();
  // Dart's [String.split] does not keep delimiters even with capturing groups.
  for (final match in RegExp(r'\S+|\s+').allMatches(input)) {
    final part = match.group(0)!;
    if (part.trim().isEmpty) {
      buffer.write(part);
      continue;
    }
    if (part.length <= chunkSize * 2) {
      buffer.write(part);
      continue;
    }
    for (var i = 0; i < part.length; i += chunkSize) {
      final end = (i + chunkSize < part.length) ? i + chunkSize : part.length;
      buffer.write(part.substring(i, end));
      if (end < part.length) buffer.write('\u200B');
    }
  }
  return buffer.toString();
}

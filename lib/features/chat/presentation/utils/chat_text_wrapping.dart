import 'package:characters/characters.dart';

/// Inserts zero-width spaces so long unbroken tokens (URLs, paths) wrap
/// inside chat bubble max-width constraints instead of clipping the viewport.
///
/// Chunking uses [Characters] grapheme clusters so emoji / combining marks
/// are never split mid-cluster.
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
    final graphemes = part.characters;
    if (graphemes.length <= chunkSize * 2) {
      buffer.write(part);
      continue;
    }
    final list = graphemes.toList();
    for (var i = 0; i < list.length; i += chunkSize) {
      final end = (i + chunkSize < list.length) ? i + chunkSize : list.length;
      buffer.write(list.sublist(i, end).join());
      if (end < list.length) buffer.write('\u200B');
    }
  }
  return buffer.toString();
}

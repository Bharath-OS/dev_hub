import 'package:characters/characters.dart';

/// Initials for avatars from a display name (spaces, emoji, non-ASCII safe).
String entityInitials(String name, {String fallback = 'W'}) {
  final cleaned = _stripLeadingNonLetterOrDigit(name.trim());
  if (cleaned.isEmpty) return fallback;

  final parts = cleaned
      .split(RegExp(r'\s+'))
      .map(_stripLeadingNonLetterOrDigit)
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return fallback;

  if (parts.length >= 2) {
    final a = _firstGrapheme(parts[0]);
    final b = _firstGrapheme(parts[1]);
    if (a.isEmpty && b.isEmpty) return fallback;
    return ('$a$b').toUpperCase();
  }

  final chars = parts.first.characters.toList();
  if (chars.isEmpty) return fallback;
  if (chars.length >= 2) {
    return '${chars[0]}${chars[1]}'.toUpperCase();
  }
  return chars.first.toUpperCase();
}

String _stripLeadingNonLetterOrDigit(String input) {
  // Keep letters/digits from any script; strip leading emoji/punctuation.
  return input.replaceFirst(RegExp(r'^[^\p{L}\p{N}]+', unicode: true), '');
}

String _firstGrapheme(String input) {
  final chars = input.characters;
  return chars.isEmpty ? '' : chars.first;
}

/// Initials for avatars from a display name (spaces, emoji, empty-safe).
String entityInitials(String name, {String fallback = 'W'}) {
  final cleaned = _stripLeadingNonAlphanumeric(name.trim());
  if (cleaned.isEmpty) return fallback;

  final parts = cleaned
      .split(RegExp(r'\s+'))
      .map(_stripLeadingNonAlphanumeric)
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return fallback;

  if (parts.length >= 2) {
    final a = _firstGrapheme(parts[0]);
    final b = _firstGrapheme(parts[1]);
    if (a.isEmpty && b.isEmpty) return fallback;
    return ('$a$b').toUpperCase();
  }

  final token = parts.first;
  final chars = _graphemes(token);
  if (chars.isEmpty) return fallback;
  if (chars.length >= 2) {
    return '${chars[0]}${chars[1]}'.toUpperCase();
  }
  return chars.first.toUpperCase();
}

String _stripLeadingNonAlphanumeric(String input) {
  return input.replaceFirst(RegExp(r'^[^A-Za-z0-9]+'), '');
}

String _firstGrapheme(String input) {
  final chars = _graphemes(input);
  return chars.isEmpty ? '' : chars.first;
}

/// Approximate grapheme split sufficient for Latin initials (avoids surrogates).
List<String> _graphemes(String input) {
  final runes = input.runes.toList();
  if (runes.isEmpty) return const [];
  return runes.map(String.fromCharCode).toList();
}

/// Email normalization, validation, and chip parsing for stakeholder invites.
abstract final class StakeholderEmail {
  StakeholderEmail._();

  static final RegExp emailPattern = RegExp(
    r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@"
    r'[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?'
    r'(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)*$',
  );

  static bool isValid(String email) {
    final value = email.trim();
    if (value.isEmpty || value.length > 254) return false;
    return emailPattern.hasMatch(value);
  }

  /// Lowercases and deduplicates while preserving first-seen order.
  static List<String> dedupeAndNormalize(Iterable<String> emails) {
    final seen = <String>{};
    final result = <String>[];
    for (final raw in emails) {
      final normalized = raw.trim().toLowerCase();
      if (normalized.isEmpty) continue;
      if (seen.add(normalized)) {
        result.add(normalized);
      }
    }
    return result;
  }

  /// Splits pasted or typed text on commas, semicolons, or whitespace.
  static List<String> parseTokens(String text) {
    return text
        .split(RegExp(r'[,;\s]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }
}

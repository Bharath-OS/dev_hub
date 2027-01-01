/// Mention parsing and suggestion filtering for team chat.
class ChatMentions {
  ChatMentions._();

  static final RegExp _mentionToken = RegExp(
    r'(^|[^A-Za-z0-9-])@([A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?)',
  );

  /// Active `@query` at the cursor, or null when the cursor is not in a mention.
  static ChatMentionQuery? queryAt(String text, int cursor) {
    if (cursor < 0 || cursor > text.length) return null;
    final before = text.substring(0, cursor);
    final at = before.lastIndexOf('@');
    if (at < 0) return null;
    if (at > 0) {
      final previous = before[at - 1];
      if (RegExp(r'[A-Za-z0-9-]').hasMatch(previous)) return null;
    }
    final fragment = before.substring(at + 1);
    if (fragment.contains(RegExp(r'\s'))) return null;
    if (fragment.isNotEmpty && !RegExp(r'^[A-Za-z0-9-]+$').hasMatch(fragment)) {
      return null;
    }
    return ChatMentionQuery(start: at, query: fragment);
  }

  static List<String> filterUsernames(List<String> usernames, String query) {
    final needle = query.trim().toLowerCase();
    final unique = <String>[];
    final seen = <String>{};
    for (final raw in usernames) {
      final name = raw.trim();
      if (name.isEmpty) continue;
      final key = name.toLowerCase();
      if (!seen.add(key)) continue;
      if (needle.isNotEmpty && !key.contains(needle)) continue;
      unique.add(name);
    }
    unique.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return unique;
  }

  /// Replaces the active `@query` with `@username ` and returns the new cursor.
  static ChatMentionInsert insert({
    required String text,
    required int cursor,
    required String username,
  }) {
    final query = queryAt(text, cursor);
    if (query == null) {
      return ChatMentionInsert(text: text, cursor: cursor);
    }
    final mention = '@${username.trim()} ';
    final next = text.replaceRange(query.start, cursor, mention);
    return ChatMentionInsert(text: next, cursor: query.start + mention.length);
  }

  static List<String> mentionedUsernames(String text) {
    final found = <String>[];
    final seen = <String>{};
    for (final match in _mentionToken.allMatches(text)) {
      final name = match.group(2) ?? '';
      if (name.isEmpty) continue;
      if (seen.add(name.toLowerCase())) found.add(name);
    }
    return found;
  }

  static bool mentionsUsername({
    required String text,
    required List<String> stored,
    required String username,
  }) {
    final needle = username.trim().toLowerCase();
    if (needle.isEmpty) return false;
    if (stored.any((item) => item.trim().toLowerCase() == needle)) return true;
    return mentionedUsernames(text).any((item) => item.toLowerCase() == needle);
  }
}

class ChatMentionQuery {
  final int start;
  final String query;

  const ChatMentionQuery({required this.start, required this.query});
}

class ChatMentionInsert {
  final String text;
  final int cursor;

  const ChatMentionInsert({required this.text, required this.cursor});
}

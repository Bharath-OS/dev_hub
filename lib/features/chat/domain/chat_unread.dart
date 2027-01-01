/// Where a team chat should land, and which mentions are still pending.
class ChatUnread {
  ChatUnread._();

  /// Index of the first unread message, or null when the chat should open at the latest message.
  static int? firstUnreadIndex({
    required List<String> messageIds,
    required String? lastReadMessageId,
  }) {
    if (messageIds.isEmpty) return null;
    final lastRead = (lastReadMessageId ?? '').trim();
    if (lastRead.isEmpty) return null;
    final index = messageIds.indexOf(lastRead);
    if (index < 0) return null;
    if (index >= messageIds.length - 1) return null;
    return index + 1;
  }

  /// Pending mentions of [username], oldest first.
  static List<String> pendingMentionIds({
    required List<ChatMentionCandidate> messages,
    required String username,
    required Set<String> visitedIds,
    required String currentUserId,
  }) {
    final pending = <String>[];
    for (final message in messages) {
      if (message.senderId == currentUserId) continue;
      if (visitedIds.contains(message.id)) continue;
      if (!message.mentions(username)) continue;
      pending.add(message.id);
    }
    return pending;
  }

  /// A landing mention is passed once the user has read a later message.
  static bool landingMentionPassed({
    required List<String> messageIds,
    required String landingMentionId,
    required String lastReadMessageId,
  }) {
    final landing = messageIds.indexOf(landingMentionId);
    final read = messageIds.indexOf(lastReadMessageId);
    if (landing < 0 || read < 0) return false;
    return read > landing;
  }
}

class ChatMentionCandidate {
  final String id;
  final String senderId;
  final String text;
  final List<String> mentionedUsernames;

  const ChatMentionCandidate({
    required this.id,
    required this.senderId,
    required this.text,
    this.mentionedUsernames = const [],
  });

  bool mentions(String username) {
    final needle = username.trim().toLowerCase();
    if (needle.isEmpty) return false;
    if (mentionedUsernames.any((item) => item.trim().toLowerCase() == needle)) {
      return true;
    }
    final pattern = RegExp(
      '(^|[^A-Za-z0-9-])@${RegExp.escape(username.trim())}([^A-Za-z0-9-]|\$)',
      caseSensitive: false,
    );
    return pattern.hasMatch(text);
  }
}

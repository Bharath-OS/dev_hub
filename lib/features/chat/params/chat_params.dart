class WatchMessagesParams {
  final String workspaceId;
  final String teamId;

  const WatchMessagesParams({
    required this.workspaceId,
    required this.teamId,
  });
}

class SendTextMessageParams {
  final String workspaceId;
  final String teamId;
  final String senderId;
  final String senderName;
  final String? senderAvatarUrl;
  final String text;

  const SendTextMessageParams({
    required this.workspaceId,
    required this.teamId,
    required this.senderId,
    required this.senderName,
    required this.text,
    this.senderAvatarUrl,
  });
}

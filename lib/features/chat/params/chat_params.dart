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

class SendMediaMessageParams {
  final String workspaceId;
  final String teamId;
  final String senderId;
  final String senderName;
  final String? senderAvatarUrl;
  /// One of image, ile or udio.
  final String type;
  final String mediaUrl;
  final String fileName;
  final int fileSizeBytes;
  final String mimeType;
  final int? durationMs;

  const SendMediaMessageParams({
    required this.workspaceId,
    required this.teamId,
    required this.senderId,
    required this.senderName,
    required this.type,
    required this.mediaUrl,
    required this.fileName,
    required this.fileSizeBytes,
    required this.mimeType,
    this.senderAvatarUrl,
    this.durationMs,
  });
}

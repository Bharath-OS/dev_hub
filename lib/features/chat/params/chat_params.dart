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
  /// One of image, file or audio.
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

class SendTaskStatusChangedMessageParams {
  final String workspaceId;
  final String teamId;
  final String senderId;
  final String senderName;
  final String? senderAvatarUrl;
  final String taskId;
  final String taskTitle;
  final String text;

  const SendTaskStatusChangedMessageParams({
    required this.workspaceId,
    required this.teamId,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.taskId,
    required this.taskTitle,
    this.senderAvatarUrl,
  });
}

class SendTaskCreatedMessageParams {
  final String workspaceId;
  final String teamId;
  final String senderId;
  final String senderName;
  final String? senderAvatarUrl;
  final String taskId;
  final String taskTitle;
  final List<String> assigneeLogins;

  const SendTaskCreatedMessageParams({
    required this.workspaceId,
    required this.teamId,
    required this.senderId,
    required this.senderName,
    required this.taskId,
    required this.taskTitle,
    this.senderAvatarUrl,
    this.assigneeLogins = const [],
  });
}

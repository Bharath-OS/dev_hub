import 'package:dev_hub/features/chat/domain/entity/task_status_chat_details.dart';

class WatchMessagesParams {
  final String workspaceId;
  final String teamId;
  final bool announcement;

  const WatchMessagesParams({
    required this.workspaceId,
    required this.teamId,
    this.announcement = false,
  });
}

class SendTextMessageParams {
  final String workspaceId;
  final String teamId;
  final String senderId;
  final String senderName;
  final String? senderAvatarUrl;
  final String text;
  /// Client-assigned doc id so offline timeout + retry reuses the same write.
  final String? messageId;
  /// When true, check server existence before writing (retry path only).
  final bool isRetry;
  final bool announcement;

  const SendTextMessageParams({
    required this.workspaceId,
    required this.teamId,
    required this.senderId,
    required this.senderName,
    required this.text,
    this.senderAvatarUrl,
    this.messageId,
    this.isRetry = false,
    this.announcement = false,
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
  /// Client-assigned doc id so offline timeout + retry reuses the same write.
  final String? messageId;
  /// When true, check server existence before writing (retry path only).
  final bool isRetry;
  final bool announcement;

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
    this.messageId,
    this.isRetry = false,
    this.announcement = false,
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
  final TaskStatusChatDetails? taskStatus;
  final int? prNumber;
  final String? prUrl;

  const SendTaskStatusChangedMessageParams({
    required this.workspaceId,
    required this.teamId,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.taskId,
    required this.taskTitle,
    this.senderAvatarUrl,
    this.taskStatus,
    this.prNumber,
    this.prUrl,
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

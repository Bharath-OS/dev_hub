import 'package:dev_hub/features/chat/domain/entity/task_status_chat_details.dart';

class MessageEntity {
  final String id;
  final String workspaceId;
  final String teamId;
  final String senderId;
  final String senderName;
  final String? senderAvatarUrl;
  final String type;
  final String text;
  final DateTime createdAt;
  final String status;
  final String? mediaUrl;
  final String? fileName;
  final int? fileSizeBytes;
  final String? mimeType;
  final int? durationMs;
  final String? taskId;
  final String? taskTitle;
  final List<String> assigneeLogins;
  final String? prEvent;
  final int? prNumber;
  final String? prTitle;
  final String? prUrl;

  /// GitHub login of whoever opened, reviewed, merged or closed the PR.
  final String? prActorLogin;
  final TaskStatusChatDetails? taskStatus;
  final List<String> mentionedUsernames;
  final String? milestoneId;
  final String? milestoneTitle;
  final String? milestoneHeadline;

  const MessageEntity({
    required this.id,
    required this.workspaceId,
    required this.teamId,
    required this.senderId,
    required this.senderName,
    required this.type,
    required this.text,
    required this.createdAt,
    required this.status,
    this.senderAvatarUrl,
    this.mediaUrl,
    this.fileName,
    this.fileSizeBytes,
    this.mimeType,
    this.durationMs,
    this.taskId,
    this.taskTitle,
    this.assigneeLogins = const [],
    this.prEvent,
    this.prNumber,
    this.prTitle,
    this.prUrl,
    this.prActorLogin,
    this.taskStatus,
    this.mentionedUsernames = const [],
    this.milestoneId,
    this.milestoneTitle,
    this.milestoneHeadline,
  });

  bool get isText => type == 'text';
  bool get isTaskCreated => type == 'taskCreated';
  bool get isTaskStatusChanged => type == 'taskStatusChanged';
  bool get isPullRequest => type == 'pullRequest';
  bool get isMilestoneCompleted => type == 'milestoneCompleted';
}

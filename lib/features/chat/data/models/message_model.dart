import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/core/utils/calendar_date.dart';
import 'package:dev_hub/features/chat/domain/entity/message_entity.dart';
import 'package:dev_hub/features/chat/domain/entity/task_status_chat_details.dart';

class MessageModel extends MessageEntity {
  const MessageModel({
    required super.id,
    required super.workspaceId,
    required super.teamId,
    required super.senderId,
    required super.senderName,
    required super.type,
    required super.text,
    required super.createdAt,
    required super.status,
    super.senderAvatarUrl,
    super.mediaUrl,
    super.fileName,
    super.fileSizeBytes,
    super.mimeType,
    super.durationMs,
    super.taskId,
    super.taskTitle,
    super.assigneeLogins = const [],
    super.prEvent,
    super.prNumber,
    super.prTitle,
    super.prUrl,
    super.taskStatus,
  });

  factory MessageModel.fromFirestore({
    required String id,
    required Map<String, dynamic> data,
  }) {
    final rawAssignees = data['assigneeLogins'];
    final assignees = rawAssignees is List
        ? rawAssignees.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : const <String>[];

    return MessageModel(
      id: id,
      workspaceId: (data['workspaceId'] ?? '').toString(),
      teamId: (data['teamId'] ?? '').toString(),
      senderId: (data['senderId'] ?? '').toString(),
      senderName: (data['senderName'] ?? '') as String,
      senderAvatarUrl: data['senderAvatarUrl'] as String?,
      type: (data['type'] ?? 'text') as String,
      text: (data['text'] ?? '') as String,
      createdAt: _parseDate(data['createdAt']) ?? DateTime.now(),
      status: (data['status'] ?? 'sent') as String,
      mediaUrl: data['mediaUrl'] as String?,
      fileName: data['fileName'] as String?,
      fileSizeBytes: (data['fileSizeBytes'] as num?)?.toInt(),
      mimeType: data['mimeType'] as String?,
      durationMs: (data['durationMs'] as num?)?.toInt(),
      taskId: data['taskId']?.toString(),
      taskTitle: data['taskTitle'] as String?,
      assigneeLogins: assignees,
      prEvent: data['prEvent']?.toString(),
      prNumber: (data['prNumber'] as num?)?.toInt(),
      prTitle: data['prTitle'] as String?,
      prUrl: data['prUrl'] as String?,
      taskStatus: data['taskToStatus'] == null
          ? null
          : TaskStatusChatDetails(
              fromStatus: data['taskFromStatus']?.toString(),
              toStatus: data['taskToStatus'].toString(),
              priority: data['taskPriority']?.toString(),
              dueDate: CalendarDate.tryParse(data['taskDueDate']),
              milestone: data['taskMilestone']?.toString(),
              githubIssueNumber: (data['taskGithubIssueNumber'] as num?)
                  ?.toInt(),
            ),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'workspaceId': workspaceId,
      'teamId': teamId,
      'senderId': senderId,
      'senderName': senderName,
      'senderAvatarUrl': senderAvatarUrl ?? '',
      'type': type,
      'text': text,
      // Client timestamp keeps orderBy stable on first snapshot (serverTimestamp
      // is null until the write is acknowledged, which breaks chat ordering).
      'createdAt': Timestamp.fromDate(createdAt),
      'status': status,
      if (mediaUrl != null) 'mediaUrl': mediaUrl,
      if (fileName != null) 'fileName': fileName,
      if (fileSizeBytes != null) 'fileSizeBytes': fileSizeBytes,
      if (mimeType != null) 'mimeType': mimeType,
      if (durationMs != null) 'durationMs': durationMs,
      if (taskId != null) 'taskId': taskId,
      if (taskTitle != null) 'taskTitle': taskTitle,
      if (assigneeLogins.isNotEmpty) 'assigneeLogins': assigneeLogins,
      if (prEvent != null) 'prEvent': prEvent,
      if (prNumber != null) 'prNumber': prNumber,
      if (prTitle != null) 'prTitle': prTitle,
      if (prUrl != null) 'prUrl': prUrl,
      if (taskStatus != null) ...{
        if (taskStatus!.fromStatus != null)
          'taskFromStatus': taskStatus!.fromStatus,
        if (taskStatus!.toStatus != null) 'taskToStatus': taskStatus!.toStatus,
        if (taskStatus!.priority != null) 'taskPriority': taskStatus!.priority,
        if (taskStatus!.dueDate != null)
          'taskDueDate': CalendarDate.formatDateOnly(taskStatus!.dueDate!),
        if (taskStatus!.milestone != null)
          'taskMilestone': taskStatus!.milestone,
        if (taskStatus!.githubIssueNumber != null)
          'taskGithubIssueNumber': taskStatus!.githubIssueNumber,
      },
    };
  }

  MessageEntity toEntity() => this;

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
    return null;
  }
}

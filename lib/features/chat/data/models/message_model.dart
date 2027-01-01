import 'package:cloud_firestore/cloud_firestore.dart';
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
    super.prActorLogin,
    super.taskStatus,
    super.mentionedUsernames = const [],
    super.milestoneId,
    super.milestoneTitle,
    super.milestoneHeadline,
  });

  factory MessageModel.fromFirestore({
    required String id,
    required Map<String, dynamic> data,
  }) {
    final rawMentions = data['mentionedUsernames'];
    final mentions = rawMentions is List
        ? rawMentions
              .map((e) => e.toString())
              .where((e) => e.isNotEmpty)
              .toList()
        : const <String>[];

    final rawAssignees = data['assigneeLogins'];
    final assignees = rawAssignees is List
        ? rawAssignees
              .map((e) => e.toString())
              .where((e) => e.isNotEmpty)
              .toList()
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
      prActorLogin: data['prActorLogin']?.toString(),
      mentionedUsernames: mentions,
      milestoneId: data['milestoneId']?.toString(),
      milestoneTitle: data['milestoneTitle']?.toString(),
      milestoneHeadline: data['milestoneHeadline']?.toString(),
      taskStatus: data['taskToStatus'] == null
          ? null
          : TaskStatusChatDetails(
              fromStatus: data['taskFromStatus']?.toString(),
              toStatus: data['taskToStatus'].toString(),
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
      if (mentionedUsernames.isNotEmpty)
        'mentionedUsernames': mentionedUsernames,
      if (milestoneId != null) 'milestoneId': milestoneId,
      if (milestoneTitle != null) 'milestoneTitle': milestoneTitle,
      if (milestoneHeadline != null) 'milestoneHeadline': milestoneHeadline,
      if (prEvent != null) 'prEvent': prEvent,
      if (prNumber != null) 'prNumber': prNumber,
      if (prTitle != null) 'prTitle': prTitle,
      if (prUrl != null) 'prUrl': prUrl,
      if (prActorLogin != null) 'prActorLogin': prActorLogin,
      if (taskStatus != null) ...{
        if (taskStatus!.fromStatus != null)
          'taskFromStatus': taskStatus!.fromStatus,
        if (taskStatus!.toStatus != null) 'taskToStatus': taskStatus!.toStatus,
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

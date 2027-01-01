import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/chat/domain/entity/message_entity.dart';
import 'package:dev_hub/features/media/domain/entity/media_kind.dart';
import 'package:dev_hub/features/media/presentation/utils/media_formatters.dart';
import 'package:intl/intl.dart';

extension MessageEntityUiMapper on MessageEntity {
  ChatMessage toChatMessage({required String currentUserId}) {
    final mediaKind = MediaKind.fromWireName(type);
    final chatType = switch (type) {
      'taskCreated' => ChatMessageType.taskCreated,
      'taskStatusChanged' => ChatMessageType.taskStatusChanged,
      'milestoneCompleted' => ChatMessageType.milestoneCompleted,
      'pullRequest' => ChatMessageType.pullRequest,
      _ => switch (mediaKind) {
        MediaKind.image => ChatMessageType.image,
        MediaKind.file => ChatMessageType.file,
        MediaKind.audio => ChatMessageType.audio,
        null => ChatMessageType.text,
      },
    };

    return ChatMessage(
      id: id,
      senderName: senderId == currentUserId ? 'You' : senderName,
      senderAvatarUrl: senderAvatarUrl,
      time: DateFormat('h:mm a').format(createdAt.toLocal()),
      isOutgoing: senderId == currentUserId,
      type: chatType,
      text: text,
      mediaUrl: mediaUrl,
      fileName: fileName,
      fileSizeBytes: fileSizeBytes,
      mimeType: mimeType,
      durationMs: durationMs,
      audioDuration: durationMs == null
          ? null
          : formatDuration(Duration(milliseconds: durationMs!)),
      taskId: taskId,
      taskTitle: taskTitle,
      assigneeLogins: assigneeLogins,
      taskStatus: taskStatus,
      milestoneId: milestoneId,
      milestoneTitle: milestoneTitle,
      milestoneHeadline: milestoneHeadline,
      prEvent: prEvent,
      prNumber: prNumber,
      prTitle: prTitle,
      prUrl: prUrl,
      prActorLogin: prActorLogin,
      prTask: _prTaskLabel(),
      status: switch (status) {
        'sending' => ChatMessageStatus.sending,
        'failed' => ChatMessageStatus.sent,
        'delivered' => ChatMessageStatus.delivered,
        'read' => ChatMessageStatus.read,
        _ => ChatMessageStatus.sent,
      },
    );
  }

  String? _prTaskLabel() {
    if (type != 'pullRequest') return null;
    final id = taskId ?? '';
    final title = taskTitle?.trim() ?? '';
    if (id.isEmpty && title.isEmpty) return null;
    if (id.isEmpty) return title;
    if (title.isEmpty) return 'Task #$id';
    return 'Task #$id · $title';
  }
}

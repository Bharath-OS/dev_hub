import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/chat/domain/entity/message_entity.dart';
import 'package:intl/intl.dart';

extension MessageEntityUiMapper on MessageEntity {
  ChatMessage toChatMessage({required String currentUserId}) {
    return ChatMessage(
      id: id,
      senderName: senderId == currentUserId ? 'You' : senderName,
      senderAvatarUrl: senderAvatarUrl,
      time: DateFormat('h:mm a').format(createdAt.toLocal()),
      isOutgoing: senderId == currentUserId,
      type: ChatMessageType.text,
      text: text,
      status: switch (status) {
        'sending' => ChatMessageStatus.sending,
        'failed' => ChatMessageStatus.sent,
        'delivered' => ChatMessageStatus.delivered,
        'read' => ChatMessageStatus.read,
        _ => ChatMessageStatus.sent,
      },
    );
  }
}

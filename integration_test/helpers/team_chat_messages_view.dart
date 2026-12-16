import 'package:dev_hub/features/chat/chat/chat_pull_request_card.dart';
import 'package:dev_hub/features/chat/chat/chat_text_message_bubble.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/chat/presentation/mappers/message_ui_mapper.dart';
import 'package:dev_hub/features/chat/domain/entity/message_entity.dart';
import 'package:material_ui/material_ui.dart';

/// Renders chat messages the same way [TeamChatScreen] does for common types.
class TeamChatMessagesView extends StatelessWidget {
  const TeamChatMessagesView({
    super.key,
    required this.messages,
    this.currentUserId = 'local-user',
  });

  final List<MessageEntity> messages;
  final String currentUserId;

  @override
  Widget build(BuildContext context) {
    final uiMessages = messages
        .map((m) => m.toChatMessage(currentUserId: currentUserId))
        .toList();

    return ListView.builder(
      itemCount: uiMessages.length,
      itemBuilder: (context, index) {
        final message = uiMessages[index];
        if (message.type == ChatMessageType.pullRequest) {
          return ChatPullRequestCard(message: message);
        }
        return ChatTextMessageBubble(message: message);
      },
    );
  }
}
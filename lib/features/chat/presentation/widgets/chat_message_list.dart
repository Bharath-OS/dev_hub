import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/chat/chat/chat_date_chip.dart';
import 'package:dev_hub/features/chat/chat/chat_pull_request_card.dart';
import 'package:dev_hub/features/chat/chat/chat_task_created_card.dart';
import 'package:dev_hub/features/chat/chat/chat_task_status_card.dart';
import 'package:dev_hub/features/chat/chat/chat_text_message_bubble.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/chat/domain/entity/message_entity.dart';
import 'package:dev_hub/features/chat/presentation/mappers/message_ui_mapper.dart';
import 'package:dev_hub/features/chat/presentation/utils/chat_date_labels.dart';
import 'package:dev_hub/features/media/presentation/widgets/media_message_bubble.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:material_ui/material_ui.dart';

/// Scrollable team chat transcript with date separators.
class ChatMessageList extends StatelessWidget {
  const ChatMessageList({
    super.key,
    required this.messages,
    required this.currentUserId,
    required this.scrollController,
    this.onOpenTask,
    this.onViewGitHub,
    this.tasksById = const {},
    this.emptyLabel = 'No messages yet.\nSay hello to the team.',
  });

  final List<MessageEntity> messages;
  final String currentUserId;
  final ScrollController scrollController;
  final void Function(ChatMessage message)? onOpenTask;
  final void Function(String url)? onViewGitHub;

  /// Loaded team tasks, used to fill in older task status messages.
  final Map<String, TasksEntity> tasksById;
  final String emptyLabel;

  @override
  Widget build(BuildContext context) {
    if (messages.isEmpty) {
      return Center(
        child: Text(
          emptyLabel,
          textAlign: TextAlign.center,
          style: AppTextStyles.body.copyWith(
            color: AppColors.mutedOf(context),
          ),
        ),
      );
    }

    final items = <_ChatListItem>[];
    for (var i = 0; i < messages.length; i++) {
      final entity = messages[i];
      if (i == 0 ||
          !chatIsSameCalendarDay(messages[i - 1].createdAt, entity.createdAt)) {
        items.add(_ChatListItem.date(entity.createdAt));
      }
      items.add(_ChatListItem.message(entity));
    }

    return ListView.builder(
      controller: scrollController,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        if (item.date != null) {
          return ChatDateChip(dateText: chatDateChipLabel(item.date!));
        }
        final entity = item.message!;
        final message = entity.toChatMessage(currentUserId: currentUserId);
        if (message.type == ChatMessageType.image ||
            message.type == ChatMessageType.file ||
            message.type == ChatMessageType.audio) {
          return MediaMessageBubble(message: message);
        }
        if (message.type == ChatMessageType.taskCreated) {
          return ChatTaskCreatedCard(
            message: message,
            onTap: onOpenTask != null ? () => onOpenTask!(message) : null,
          );
        }
        if (message.type == ChatMessageType.taskStatusChanged) {
          final hasTask = (message.taskId ?? '').isNotEmpty;
          return ChatTaskStatusCard(
            message: message,
            liveTask: tasksById[message.taskId],
            onOpenTask: hasTask && onOpenTask != null
                ? () => onOpenTask!(message)
                : null,
            onViewGitHub: onViewGitHub,
          );
        }
        if (message.type == ChatMessageType.pullRequest) {
          return ChatPullRequestCard(
            message: message,
            onOpenTask: message.taskId != null && onOpenTask != null
                ? () => onOpenTask!(message)
                : null,
            onViewGitHub: message.prUrl != null && onViewGitHub != null
                ? () => onViewGitHub!(message.prUrl!)
                : null,
          );
        }
        return ChatTextMessageBubble(message: message);
      },
    );
  }
}

class _ChatListItem {
  const _ChatListItem.date(this.date) : message = null;
  const _ChatListItem.message(this.message) : date = null;

  final DateTime? date;
  final MessageEntity? message;
}
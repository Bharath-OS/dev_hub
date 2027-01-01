import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/chat/chat/chat_date_chip.dart';
import 'package:dev_hub/features/chat/chat/chat_milestone_card.dart';
import 'package:dev_hub/features/chat/chat/chat_task_card.dart';
import 'package:dev_hub/features/chat/chat/chat_text_message_bubble.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/chat/domain/entity/message_entity.dart';
import 'package:dev_hub/features/chat/domain/task_chat_visibility.dart';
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
    this.onOpenMilestone,
    this.onViewGitHub,
    this.tasksById = const {},
    this.emptyLabel = 'No messages yet.\nSay hello to the team.',
    this.messageKeys,
  });

  final List<MessageEntity> messages;
  final String currentUserId;
  final ScrollController scrollController;
  final void Function(ChatMessage message)? onOpenTask;
  final VoidCallback? onOpenMilestone;
  final void Function(String url)? onViewGitHub;

  /// Loaded team tasks, used to fill in older task messages.
  final Map<String, TasksEntity> tasksById;
  final String emptyLabel;

  /// Optional keys used to jump to a message or measure what is on screen.
  final Map<String, GlobalKey>? messageKeys;

  @override
  Widget build(BuildContext context) {
    if (messages.isEmpty) {
      return Center(
        child: Text(
          emptyLabel,
          textAlign: TextAlign.center,
          style: AppTextStyles.body.copyWith(color: AppColors.mutedOf(context)),
        ),
      );
    }

    final visibleMessages = [
      for (final message in messages)
        if (TaskChatVisibility.showsMessage(
          message,
          linkedToGitHub: tasksById[message.taskId]?.hasGitHubIssue,
        ))
          message,
    ];

    if (visibleMessages.isEmpty) {
      return Center(
        child: Text(
          emptyLabel,
          textAlign: TextAlign.center,
          style: AppTextStyles.body.copyWith(color: AppColors.mutedOf(context)),
        ),
      );
    }

    final items = <_ChatListItem>[];
    for (var i = 0; i < visibleMessages.length; i++) {
      final entity = visibleMessages[i];
      if (i == 0 ||
          !chatIsSameCalendarDay(
            visibleMessages[i - 1].createdAt,
            entity.createdAt,
          )) {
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
        final Widget child;
        if (message.type == ChatMessageType.image ||
            message.type == ChatMessageType.file ||
            message.type == ChatMessageType.audio) {
          child = MediaMessageBubble(message: message);
        } else if (message.type == ChatMessageType.milestoneCompleted) {
          child = ChatMilestoneCard(
            key: ValueKey(message.id),
            message: message,
            onTap: onOpenMilestone,
          );
        } else if (message.type == ChatMessageType.taskCreated ||
            message.type == ChatMessageType.taskStatusChanged ||
            message.type == ChatMessageType.pullRequest) {
          final hasTask = (message.taskId ?? '').isNotEmpty;
          child = ChatTaskCard(
            key: ValueKey(message.id),
            message: message,
            liveTask: tasksById[message.taskId],
            onTap: hasTask && onOpenTask != null
                ? () => onOpenTask!(message)
                : null,
            onViewPullRequest: onViewGitHub,
          );
        } else {
          child = ChatTextMessageBubble(message: message);
        }
        final messageKey = messageKeys?[message.id];
        if (messageKey == null) return child;
        return KeyedSubtree(key: messageKey, child: child);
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

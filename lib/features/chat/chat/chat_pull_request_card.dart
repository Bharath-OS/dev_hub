import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/features/chat/chat/chat_activity_card.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/chat/domain/entity/message_entity.dart';
import 'package:dev_hub/features/chat/domain/entity/pull_request_chat_event.dart';
import 'package:dev_hub/features/chat/domain/mappers/pull_request_chat_card_model.dart';
import 'package:material_ui/material_ui.dart';

class ChatPullRequestCard extends StatelessWidget {
  final ChatMessage message;
  final VoidCallback? onViewGitHub;
  final VoidCallback? onOpenTask;

  const ChatPullRequestCard({
    super.key,
    required this.message,
    this.onViewGitHub,
    this.onOpenTask,
  });

  @override
  Widget build(BuildContext context) {
    final entity = MessageEntity(
      id: message.id,
      workspaceId: '',
      teamId: '',
      senderId: 'github',
      senderName: message.senderName,
      type: 'pullRequest',
      text: message.text ?? '',
      createdAt: DateTime.now(),
      status: 'sent',
      prEvent: message.prEvent,
      prNumber: message.prNumber,
      prTitle: message.prTitle,
      prUrl: message.prUrl,
      taskId: message.taskId,
      taskTitle: message.taskTitle,
    );
    final model = PullRequestChatCardModel.fromMessage(entity);
    final theme = _CardTheme.forEvent(context, model.event);

    return ChatActivityCard(
      theme: theme,
      headline: model.headline,
      chipLabel: model.prNumber != null ? '#${model.prNumber}' : null,
      title: model.prTitle,
      onTap: onOpenTask,
      details: [
        const SizedBox(height: AppSpacing.sm),
        ChatActivityDetailRow(
          icon: Icons.assignment_outlined,
          label: model.taskLabel,
        ),
      ],
      action: FilledButton.tonalIcon(
        onPressed: message.prUrl != null ? onViewGitHub : null,
        icon: const Icon(Icons.open_in_new, size: 16),
        label: const Text('GitHub'),
        style: ChatActivityCard.actionStyle(theme),
      ),
      time: message.time,
    );
  }
}

class _CardTheme {
  static ChatActivityCardTheme forEvent(
    BuildContext context,
    PullRequestChatEvent event,
  ) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return switch (event) {
      PullRequestChatEvent.merged => ChatActivityCardTheme(
          accent: AppColors.accentOf(context),
          headerBackground: dark
              ? AppColors.darkPrimaryContainer
              : AppColors.chatPrMergedHeader,
          chipBackground: dark
              ? AppColors.darkNeutralContainer
              : AppColors.chatPrMergedChip,
          borderColor: AppColors.borderOf(context),
          icon: Icons.merge_type_rounded,
        ),
      PullRequestChatEvent.closed => ChatActivityCardTheme(
          accent: AppColors.warningOf(context),
          headerBackground: AppColors.warningContainerOf(context),
          chipBackground: AppColors.warningContainerOf(context),
          borderColor: AppColors.onWarningContainerOf(context),
          icon: Icons.cancel_outlined,
        ),
      PullRequestChatEvent.approved => ChatActivityCardTheme(
          accent: AppColors.successOf(context),
          headerBackground: AppColors.successContainerOf(context),
          chipBackground: AppColors.successContainerOf(context),
          borderColor: AppColors.onSuccessContainerOf(context),
          icon: Icons.verified_outlined,
        ),
      PullRequestChatEvent.opened => ChatActivityCardTheme(
          accent: AppColors.infoOf(context),
          headerBackground: AppColors.infoContainerOf(context),
          chipBackground: AppColors.infoContainerOf(context),
          borderColor: AppColors.borderOf(context),
          icon: Icons.call_merge_rounded,
        ),
      PullRequestChatEvent.unknown => ChatActivityCardTheme(
          accent: AppColors.accentOf(context),
          headerBackground: AppColors.softSurfaceOf(context),
          chipBackground: dark
              ? AppColors.darkNeutralContainer
              : AppColors.primaryFixed,
          borderColor: AppColors.borderOf(context),
          icon: Icons.merge_type_rounded,
        ),
    };
  }
}
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/chat/domain/entity/message_entity.dart';
import 'package:dev_hub/features/chat/domain/entity/pull_request_chat_event.dart';
import 'package:dev_hub/features/chat/domain/mappers/pull_request_chat_card_model.dart';
import 'package:dev_hub/features/chat/presentation/utils/chat_bubble_layout.dart';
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
    final theme = _CardTheme.forEvent(model.event);

    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: ChatBubbleLayout.maxContentWidth(context),
        ),
        child: Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: AppSpacing.md),
          color: AppColors.cardOf(context),
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.mdBorderRadius,
            side: BorderSide(color: theme.borderColor),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onOpenTask,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm + 2,
                  ),
                  decoration: BoxDecoration(
                    color: theme.headerBackground,
                  ),
                  child: Row(
                    children: [
                      Icon(theme.icon, color: theme.accent, size: 20),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          model.headline,
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                      ),
                      if (model.prNumber != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: theme.chipBackground,
                            borderRadius: AppRadius.smBorderRadius,
                          ),
                          child: Text(
                            '#${model.prNumber}',
                            style: AppTextStyles.caption.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.accent,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        model.prTitle,
                        style: AppTextStyles.body.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Icon(
                            Icons.assignment_outlined,
                            size: 16,
                            color: AppColors.mutedTextColor,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              model.taskLabel,
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.mutedTextColor,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          FilledButton.tonalIcon(
                            onPressed:
                                message.prUrl != null ? onViewGitHub : null,
                            icon: const Icon(Icons.open_in_new, size: 16),
                            label: const Text('GitHub'),
                            style: FilledButton.styleFrom(
                              backgroundColor: theme.chipBackground,
                              foregroundColor: theme.accent,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            message.time,
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.mutedTextColor,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CardTheme {
  final Color accent;
  final Color headerBackground;
  final Color chipBackground;
  final Color borderColor;
  final IconData icon;

  const _CardTheme({
    required this.accent,
    required this.headerBackground,
    required this.chipBackground,
    required this.borderColor,
    required this.icon,
  });

  static _CardTheme forEvent(PullRequestChatEvent event) {
    return switch (event) {
      PullRequestChatEvent.merged => const _CardTheme(
          accent: AppColors.primary,
          headerBackground: AppColors.chatPrMergedHeader,
          chipBackground: AppColors.chatPrMergedChip,
          borderColor: AppColors.chatPrMergedBorder,
          icon: Icons.merge_type_rounded,
        ),
      PullRequestChatEvent.closed => const _CardTheme(
          accent: AppColors.chatPrClosedAccent,
          headerBackground: AppColors.chatPrClosedHeader,
          chipBackground: AppColors.chatPrClosedChip,
          borderColor: AppColors.chatPrClosedBorder,
          icon: Icons.cancel_outlined,
        ),
      PullRequestChatEvent.approved => const _CardTheme(
          accent: AppColors.chatPrApprovedAccent,
          headerBackground: AppColors.chatPrApprovedHeader,
          chipBackground: AppColors.chatPrApprovedChip,
          borderColor: AppColors.chatPrApprovedBorder,
          icon: Icons.verified_outlined,
        ),
      PullRequestChatEvent.opened => const _CardTheme(
          accent: AppColors.chatPrOpenedAccent,
          headerBackground: AppColors.chatPrOpenedHeader,
          chipBackground: AppColors.chatPrOpenedChip,
          borderColor: AppColors.chatPrOpenedBorder,
          icon: Icons.call_merge_rounded,
        ),
      PullRequestChatEvent.unknown => const _CardTheme(
          accent: AppColors.primary,
          headerBackground: AppColors.surfaceContainerLow,
          chipBackground: AppColors.primaryFixed,
          borderColor: AppColors.border,
          icon: Icons.merge_type_rounded,
        ),
    };
  }
}
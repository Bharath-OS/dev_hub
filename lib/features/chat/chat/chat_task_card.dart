import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/chat/domain/mappers/task_chat_card_model.dart';
import 'package:dev_hub/features/chat/presentation/utils/chat_bubble_layout.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:material_ui/material_ui.dart';

/// Compact team chat card for every task event: creation, status changes and
/// pull request activity. Tapping the card opens the task.
class ChatTaskCard extends StatelessWidget {
  final ChatMessage message;

  /// Current task, used to fill gaps in older messages.
  final TasksEntity? liveTask;
  final VoidCallback? onTap;
  final ValueChanged<String>? onViewPullRequest;

  const ChatTaskCard({
    super.key,
    required this.message,
    this.liveTask,
    this.onTap,
    this.onViewPullRequest,
  });

  TaskChatCardModel _model() => switch (message.type) {
    ChatMessageType.taskCreated => TaskChatCardModel.created(
      actor: message.senderName,
      taskTitle: message.taskTitle,
      assignees: message.assigneeLogins,
    ),
    ChatMessageType.pullRequest => TaskChatCardModel.pullRequest(
      event: message.prEvent,
      actor: message.prActorLogin,
      taskTitle: message.taskTitle,
      prTitle: message.prTitle,
      details: message.taskStatus,
      prNumber: message.prNumber,
      prUrl: message.prUrl,
      liveTask: liveTask,
    ),
    _ => TaskChatCardModel.statusChanged(
      actor: message.senderName,
      text: message.text ?? '',
      taskTitle: message.taskTitle,
      details: message.taskStatus,
      prNumber: message.prNumber,
      prUrl: message.prUrl,
      liveTask: liveTask,
    ),
  };

  (IconData, Color) _icon(BuildContext context, TaskChatAction action) =>
      switch (action) {
        TaskChatAction.created => (
          Icons.assignment_turned_in_outlined,
          AppColors.accentOf(context),
        ),
        TaskChatAction.started => (
          Icons.play_circle_outline_rounded,
          AppColors.infoOf(context),
        ),
        TaskChatAction.inProgress => (
          Icons.timelapse_rounded,
          AppColors.warningOf(context),
        ),
        TaskChatAction.completed => (
          Icons.check_circle_outline_rounded,
          AppColors.successOf(context),
        ),
        TaskChatAction.reopened => (
          Icons.replay_rounded,
          AppColors.infoOf(context),
        ),
        TaskChatAction.movedToCreated => (
          Icons.undo_rounded,
          AppColors.mutedOf(context),
        ),
        TaskChatAction.updated => (
          Icons.assignment_outlined,
          AppColors.accentOf(context),
        ),
      };

  @override
  Widget build(BuildContext context) {
    final model = _model();
    final (icon, iconColor) = _icon(context, model.action);
    final prUrl = model.prUrl;

    final baseStyle = AppTextStyles.bodyCompact.copyWith(
      color: AppColors.mutedOf(context),
      height: 1.4,
    );
    final boldStyle = baseStyle.copyWith(
      fontWeight: FontWeight.w700,
      color: AppColors.headingOf(context),
    );

    return Align(
      alignment: message.isOutgoing
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: ChatBubbleLayout.maxContentWidth(context),
        ),
        child: Material(
          color: AppColors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: EdgeInsets.fromLTRB(16, 16, 16, prUrl == null ? 16 : 10),
              decoration: BoxDecoration(
                color: AppColors.cardOf(context),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderOf(context)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.chatBubbleShadow(context),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, size: 18, color: iconColor),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          model.headline,
                          style: AppTextStyles.bodyCompactMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.headingOf(context),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        message.time,
                        style: AppTextStyles.captionSmall.copyWith(
                          color: AppColors.mutedOf(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text.rich(
                    TextSpan(
                      children: [
                        for (final part in model.sentence)
                          TextSpan(
                            text: part.text,
                            style: part.emphasized ? boldStyle : baseStyle,
                          ),
                      ],
                    ),
                    softWrap: true,
                    overflow: TextOverflow.visible,
                  ),
                  if (prUrl != null) ...[
                    const SizedBox(height: 2),
                    _PullRequestLink(
                      label: model.prLabel,
                      style: baseStyle,
                      onTap: onViewPullRequest == null
                          ? null
                          : () => onViewPullRequest!(prUrl),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PullRequestLink extends StatelessWidget {
  final String label;
  final TextStyle style;
  final VoidCallback? onTap;

  const _PullRequestLink({
    required this.label,
    required this.style,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppColors.linkOf(context);
    return Semantics(
      link: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  style: style.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.underline,
                    decorationColor: color,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.open_in_new_rounded, size: 14, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

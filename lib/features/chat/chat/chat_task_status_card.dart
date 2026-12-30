import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/chat/chat/chat_activity_card.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/chat/domain/mappers/task_status_chat_card_model.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_priority_styles.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Team chat card for a manual task status change.
class ChatTaskStatusCard extends StatelessWidget {
  final ChatMessage message;

  /// Current task, used only when the message stored no snapshot.
  final TasksEntity? liveTask;
  final VoidCallback? onOpenTask;
  final ValueChanged<String>? onViewGitHub;

  const ChatTaskStatusCard({
    super.key,
    required this.message,
    this.liveTask,
    this.onOpenTask,
    this.onViewGitHub,
  });

  @override
  Widget build(BuildContext context) {
    final model = TaskStatusChatCardModel.from(
      text: message.text ?? '',
      taskTitle: message.taskTitle,
      details: message.taskStatus,
      assigneeLogins: message.assigneeLogins,
      prNumber: message.prNumber,
      prUrl: message.prUrl,
      liveTask: liveTask,
    );
    final theme = _themeFor(context, model.toStatus);
    final prUrl = model.prUrl;
    final canOpenPr = prUrl != null && onViewGitHub != null;

    final rows = <Widget>[
      ChatActivityDetailRow(
        icon: Icons.person_outline,
        label: 'Updated by ${message.isOutgoing ? 'you' : message.senderName}',
        maxLines: 1,
      ),
      if (model.toStatus != null)
        ChatActivityDetailRow(
          icon: Icons.swap_horiz_rounded,
          label: model.fromStatus == null
              ? 'Status: ${TaskStatusWorkflow.label(model.toStatus!)}'
              : '${TaskStatusWorkflow.label(model.fromStatus!)} to '
                    '${TaskStatusWorkflow.label(model.toStatus!)}',
          color: AppColors.headingOf(context),
        ),
      if (model.hasDetails) ...[
        ChatActivityDetailRow(
          icon: Icons.group_outlined,
          label: model.assignees.isEmpty
              ? 'Unassigned'
              : model.assignees.map((a) => '@$a').join(', '),
          maxLines: 1,
        ),
        ChatActivityDetailRow(
          icon: Icons.calendar_today_outlined,
          label: model.dueDate == null
              ? 'No due date'
              : 'Due ${DateFormat('MMM d, yyyy').format(model.dueDate!)}',
          maxLines: 1,
        ),
        if (model.milestone != null)
          ChatActivityDetailRow(
            icon: Icons.flag_outlined,
            label: model.milestone!,
            maxLines: 1,
          ),
        if (model.supportsPullRequest) ...[
          ChatActivityDetailRow(
            icon: Icons.adjust_rounded,
            label: 'GitHub issue #${model.githubIssueNumber}',
            maxLines: 1,
          ),
          ChatActivityDetailRow(
            icon: Icons.call_merge_rounded,
            label: model.prNumber == null
                ? 'No PR linked'
                : 'PR #${model.prNumber}',
            color: model.prNumber == null ? null : AppColors.accentOf(context),
            maxLines: 1,
          ),
        ],
      ],
    ];

    final priority = model.priority == null
        ? null
        : TaskPriorityStyles.of(context, model.priority!);

    return ChatActivityCard(
      theme: theme,
      alignment: message.isOutgoing
          ? Alignment.centerRight
          : Alignment.centerLeft,
      headline: model.headline,
      title: model.title,
      onTap: onOpenTask,
      details: [
        if (priority != null) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: priority.background,
              borderRadius: AppRadius.fullBorderRadius,
            ),
            child: Text(
              '${priority.label} priority',
              style: AppTextStyles.captionSmall.copyWith(
                color: priority.accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: 6),
          rows[i],
        ],
      ],
      action: canOpenPr
          ? FilledButton.tonalIcon(
              onPressed: () => onViewGitHub!(prUrl),
              icon: const Icon(Icons.open_in_new, size: 16),
              label: const Text('View PR'),
              style: ChatActivityCard.actionStyle(theme),
            )
          : onOpenTask == null
          ? null
          : FilledButton.tonal(
              onPressed: onOpenTask,
              style: ChatActivityCard.actionStyle(theme),
              child: const Text('Open task'),
            ),
      time: message.time,
    );
  }

  ChatActivityCardTheme _themeFor(BuildContext context, TaskStatus? status) {
    ChatActivityCardTheme build(Color accent, Color fill, IconData icon) {
      return ChatActivityCardTheme(
        accent: accent,
        headerBackground: fill,
        chipBackground: fill,
        borderColor: AppColors.borderOf(context),
        icon: icon,
      );
    }

    return switch (status) {
      TaskStatus.completed || TaskStatus.closed => build(
        AppColors.successOf(context),
        AppColors.successContainerOf(context),
        Icons.check_circle_outline,
      ),
      TaskStatus.inProgress => build(
        AppColors.warningOf(context),
        AppColors.warningContainerOf(context),
        Icons.pending_outlined,
      ),
      TaskStatus.started => build(
        AppColors.infoOf(context),
        AppColors.infoContainerOf(context),
        Icons.play_circle_outline,
      ),
      TaskStatus.created || null => build(
        AppColors.accentOf(context),
        AppColors.primaryFixedOf(context),
        Icons.assignment_outlined,
      ),
    };
  }
}

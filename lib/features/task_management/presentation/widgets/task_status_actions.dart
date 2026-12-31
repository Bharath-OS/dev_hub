import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';
import 'package:material_ui/material_ui.dart';

/// Workflow status buttons for task detail (presentation only; mutations via use case).
class TaskStatusActions extends StatelessWidget {
  final TaskStatus status;
  final bool enabled;
  final bool completionBlocked;
  final ValueChanged<TaskStatus> onTransition;

  const TaskStatusActions({
    super.key,
    required this.status,
    required this.enabled,
    required this.onTransition,
    this.completionBlocked = false,
  });

  @override
  Widget build(BuildContext context) {
    final transitions = TaskStatusWorkflow.availableTransitions(status);
    if (transitions.isEmpty) return const SizedBox.shrink();

    final primary = TaskStatusWorkflow.primaryTransition(status);
    final accent = AppColors.accentOf(context);
    final border = AppColors.borderOf(context);
    final showCompletionNote =
        completionBlocked && transitions.contains(TaskStatus.completed);

    bool canPress(TaskStatus target) {
      if (!enabled) return false;
      if (completionBlocked && TaskStatusWorkflow.isFinished(target)) {
        return false;
      }
      return true;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (primary != null && transitions.contains(primary))
          FilledButton.icon(
            onPressed: canPress(primary) ? () => onTransition(primary) : null,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryFillOf(context),
              foregroundColor: AppColors.onPrimaryFillOf(context),
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            ),
            icon: Icon(_iconFor(primary), color: AppColors.onPrimaryFillOf(context)),
            label: Text(
              TaskStatusWorkflow.actionLabel(status, primary),
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.onPrimaryFillOf(context),
              ),
            ),
          ),
        ...transitions.where((t) => t != primary).map((target) {
          return Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: OutlinedButton.icon(
              onPressed: canPress(target) ? () => onTransition(target) : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: accent,
                side: BorderSide(color: border),
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              ),
              icon: Icon(_iconFor(target), size: 18, color: accent),
              label: Text(
                TaskStatusWorkflow.actionLabel(status, target),
                style: AppTextStyles.bodyMedium.copyWith(color: accent),
              ),
            ),
          );
        }),
        if (showCompletionNote) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            TaskStatusWorkflow.openPullRequestCompletionNote,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.mutedOf(context),
            ),
          ),
        ],
      ],
    );
  }

  IconData _iconFor(TaskStatus target) {
    return switch (target) {
      TaskStatus.started => Icons.play_arrow_rounded,
      TaskStatus.inProgress => Icons.timelapse_rounded,
      TaskStatus.completed => Icons.check_circle_outline,
      TaskStatus.closed => Icons.check_circle_outline,
      TaskStatus.created => Icons.inbox_outlined,
    };
  }
}

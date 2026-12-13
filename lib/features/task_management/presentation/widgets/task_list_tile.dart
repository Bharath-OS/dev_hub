import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class TaskListTile extends StatelessWidget {
  final TasksEntity task;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onComplete;
  final VoidCallback? onDelete;
  final bool canEditOrComplete;
  final bool canDelete;
  final String? workspaceLabel;
  final String? teamLabel;

  const TaskListTile({
    super.key,
    required this.task,
    required this.onTap,
    this.onEdit,
    this.onComplete,
    this.onDelete,
    this.canEditOrComplete = false,
    this.canDelete = false,
    this.workspaceLabel,
    this.teamLabel,
  });

  @override
  Widget build(BuildContext context) {
    final priorityStyle = _priorityStyle(task.priority);
    final statusLabel = _statusLabel(task.status);
    final dateLabel = task.dueDate != null
        ? 'Due ${DateFormat('MMM d').format(task.dueDate!)}'
        : DateFormat('MMM d, yyyy').format(task.createdAt);
    final assigneeLabel = task.assignees.isEmpty
        ? 'Unassigned'
        : task.assignees.length == 1
            ? task.assignees.first.memberName
            : '${task.assignees.first.memberName} +${task.assignees.length - 1}';

    final showMenu = canEditOrComplete || canDelete;

    return Material(
      color: AppColors.white,
      borderRadius: AppRadius.mdBorderRadius,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdBorderRadius,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: AppRadius.mdBorderRadius,
            border: Border.all(color: AppColors.border),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 4,
                  decoration: BoxDecoration(
                    color: priorityStyle.accent,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(AppRadius.md),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                task.title,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.onSurface,
                                ),
                              ),
                            ),
                            if (canEditOrComplete &&
                                task.status != TaskStatus.done &&
                                onComplete != null)
                              IconButton(
                                tooltip: 'Mark as complete',
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 36,
                                  minHeight: 36,
                                ),
                                onPressed: onComplete,
                                icon: const Icon(
                                  Icons.check_circle_outline,
                                  size: 22,
                                  color: AppColors.success,
                                ),
                              ),
                            if (showMenu)
                              PopupMenuButton<String>(
                                padding: EdgeInsets.zero,
                                icon: const Icon(
                                  Icons.more_vert,
                                  size: 20,
                                  color: AppColors.mutedTextColor,
                                ),
                                onSelected: (value) {
                                  if (value == 'edit') {
                                    onEdit?.call();
                                  } else if (value == 'complete') {
                                    onComplete?.call();
                                  } else if (value == 'delete') {
                                    onDelete?.call();
                                  }
                                },
                                itemBuilder: (context) => [
                                  if (canEditOrComplete)
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.edit_outlined,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Edit',
                                            style: AppTextStyles.caption
                                                .copyWith(
                                              color: AppColors.headingTextColor,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  if (canEditOrComplete &&
                                      task.status != TaskStatus.done)
                                    PopupMenuItem(
                                      value: 'complete',
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.check_circle_outline,
                                            size: 18,
                                            color: AppColors.success,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Mark as complete',
                                            style: AppTextStyles.caption
                                                .copyWith(
                                              color: AppColors.headingTextColor,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  if (canDelete)
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.delete_outline,
                                            size: 18,
                                            color: AppColors.error,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Delete',
                                            style: AppTextStyles.caption
                                                .copyWith(
                                              color: AppColors.error,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                          ],
                        ),
                        if (task.description.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            task.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.mutedTextColor,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _MetaChip(
                              icon: Icons.flag_outlined,
                              label: priorityStyle.label,
                              foreground: priorityStyle.accent,
                              background: priorityStyle.background,
                            ),
                            _MetaChip(
                              icon: Icons.person_outline,
                              label: assigneeLabel,
                            ),
                            _MetaChip(
                              icon: Icons.circle,
                              label: statusLabel,
                              foreground: task.isOverdue
                                  ? AppColors.error
                                  : null,
                            ),
                            if (workspaceLabel != null &&
                                workspaceLabel!.isNotEmpty)
                              _MetaChip(
                                icon: Icons.workspaces_outline,
                                label: workspaceLabel!,
                              ),
                            if (teamLabel != null && teamLabel!.isNotEmpty)
                              _MetaChip(
                                icon: Icons.groups_outlined,
                                label: teamLabel!,
                              ),
                            if (task.milestone != null &&
                                task.milestone!.isNotEmpty)
                              _MetaChip(
                                icon: Icons.timeline_outlined,
                                label: task.milestone!,
                              ),
                            _MetaChip(
                              icon: Icons.calendar_today_outlined,
                              label: dateLabel,
                              foreground: task.isOverdue
                                  ? AppColors.error
                                  : null,
                            ),
                            if (task.hasPullRequest)
                              const _MetaChip(
                                icon: Icons.merge_type_rounded,
                                label: 'PR',
                                foreground: AppColors.primary,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _statusLabel(TaskStatus status) {
    switch (status) {
      case TaskStatus.todo:
        return 'To Do';
      case TaskStatus.inProgress:
        return 'In Progress';
      case TaskStatus.inReview:
        return 'In Review';
      case TaskStatus.done:
        return 'Done';
    }
  }

  _PriorityChipStyle _priorityStyle(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.critical:
        return const _PriorityChipStyle(
          label: 'Critical',
          accent: Color(0xFFDC2626),
          background: Color(0xFFFEE2E2),
        );
      case TaskPriority.high:
        return const _PriorityChipStyle(
          label: 'High',
          accent: Color(0xFFF59E0B),
          background: Color(0xFFFEF3C7),
        );
      case TaskPriority.medium:
        return const _PriorityChipStyle(
          label: 'Medium',
          accent: Color(0xFF3B82F6),
          background: Color(0xFFDBEAFE),
        );
      case TaskPriority.low:
        return const _PriorityChipStyle(
          label: 'Low',
          accent: Color(0xFF9CA3AF),
          background: Color(0xFFF3F4F6),
        );
    }
  }
}

class _PriorityChipStyle {
  final String label;
  final Color accent;
  final Color background;

  const _PriorityChipStyle({
    required this.label,
    required this.accent,
    required this.background,
  });
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? foreground;
  final Color? background;

  const _MetaChip({
    required this.icon,
    required this.label,
    this.foreground,
    this.background,
  });

  @override
  Widget build(BuildContext context) {
    final fg = foreground ?? AppColors.headingTextColor;
    final bg = background ?? AppColors.surfaceContainerLow;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.smBorderRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: foreground ?? AppColors.mutedTextColor),
          const SizedBox(width: 4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 140),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

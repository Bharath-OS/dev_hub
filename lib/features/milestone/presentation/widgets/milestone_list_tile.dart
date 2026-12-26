import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/milestone/domain/entity/milestone_entity.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

class MilestoneListTile extends StatelessWidget {
  final MilestoneEntity milestone;
  final bool canManage;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onClose;
  final VoidCallback? onReopen;
  final VoidCallback? onDelete;

  const MilestoneListTile({
    super.key,
    required this.milestone,
    required this.canManage,
    this.onTap,
    this.onEdit,
    this.onClose,
    this.onReopen,
    this.onDelete,
  });

  bool get _isOverdue => milestone.isOverdue;

  Color get _accentColor {
    if (milestone.isClosed) return AppColors.outline;
    if (_isOverdue) return AppColors.warning;
    return AppColors.primaryContainer;
  }

  String get _statusLabel {
    if (milestone.isClosed) return 'CLOSED';
    if (_isOverdue) return 'OVERDUE';
    if (milestone.totalIssueCount == 0) return 'PLANNED';
    if (milestone.progress >= 1) return 'COMPLETE';
    return 'IN PROGRESS';
  }

  Color get _statusFg {
    if (milestone.isClosed) return AppColors.mutedTextColor;
    if (_isOverdue) return AppColors.onWarningContainer;
    if (milestone.progress >= 1) return AppColors.onSuccessContainer;
    return AppColors.surfaceTint;
  }

  Color get _statusBg {
    if (milestone.isClosed) return AppColors.surfaceContainerHigh;
    if (_isOverdue) return AppColors.warningContainer;
    if (milestone.progress >= 1) return AppColors.successContainer;
    return AppColors.pillBackground;
  }

  @override
  Widget build(BuildContext context) {
    final percent = (milestone.progress * 100).clamp(0, 100).toInt();
    final dueLabel = milestone.dueDate == null
        ? 'No due date'
        : DateFormat.yMMMd().format(milestone.dueDate!);
    final remaining = milestone.openIssueCount;

    return Material(
      color: AppColors.white,
      borderRadius: AppRadius.lgBorderRadius,
      elevation: 0,
      shadowColor: AppColors.transparent,
      child: InkWell(
        onTap: onTap ?? (canManage ? onEdit : null),
        borderRadius: AppRadius.lgBorderRadius,
        child: Ink(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: AppRadius.lgBorderRadius,
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.cardShadow,
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.paddingCard),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _accentColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _statusBg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _statusLabel,
                        style: AppTextStyles.caption.copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                          color: _statusFg,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 13,
                      color: _isOverdue
                          ? AppColors.warning
                          : AppColors.mutedTextColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      dueLabel,
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _isOverdue
                            ? AppColors.onWarningContainer
                            : AppColors.mutedTextColor,
                      ),
                    ),
                    if (canManage) ...[
                      const SizedBox(width: 4),
                      PopupMenuButton<String>(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        icon: const Icon(
                          Icons.more_horiz_rounded,
                          size: 22,
                          color: AppColors.onSurfaceVariant,
                        ),
                        tooltip: 'Milestone actions',
                        onSelected: (value) {
                          switch (value) {
                            case 'edit':
                              onEdit?.call();
                            case 'close':
                              onClose?.call();
                            case 'reopen':
                              onReopen?.call();
                            case 'delete':
                              onDelete?.call();
                          }
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                            value: 'edit',
                            child: ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(Icons.edit_outlined, size: 20),
                              title: Text('Edit'),
                            ),
                          ),
                          if (milestone.isClosed)
                            const PopupMenuItem(
                              value: 'reopen',
                              child: ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(
                                  Icons.lock_open_outlined,
                                  size: 20,
                                ),
                                title: Text('Reopen'),
                              ),
                            )
                          else
                            const PopupMenuItem(
                              value: 'close',
                              child: ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(
                                  Icons.check_circle_outline,
                                  size: 20,
                                ),
                                title: Text('Close'),
                              ),
                            ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                Icons.delete_outline,
                                size: 20,
                                color: AppColors.error,
                              ),
                              title: Text(
                                'Delete',
                                style: TextStyle(color: AppColors.error),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.sm + 2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        milestone.title,
                        style: AppTextStyles.title.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.headingTextColor,
                          height: 1.25,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '$percent%',
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _accentColor,
                      ),
                    ),
                  ],
                ),
                if (milestone.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    milestone.description.trim(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 13,
                      height: 1.35,
                      color: AppColors.mutedTextColor,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm + 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: milestone.progress.clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: AppColors.outlineVariant.withValues(
                      alpha: 0.45,
                    ),
                    valueColor: AlwaysStoppedAnimation<Color>(_accentColor),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    _StatChip(
                      icon: Icons.task_alt_rounded,
                      label:
                          '${milestone.closedIssueCount}/${milestone.totalIssueCount} done',
                    ),
                    const SizedBox(width: 8),
                    _StatChip(
                      icon: Icons.pending_actions_outlined,
                      label: remaining == 1 ? '1 open' : '$remaining open',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _StatChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.surfaceTint),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

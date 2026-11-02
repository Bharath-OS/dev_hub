import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/milestone/domain/entity/milestone_entity.dart';
import 'package:flutter/material.dart';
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

  @override
  Widget build(BuildContext context) {
    final percent = (milestone.progress * 100).clamp(0, 100).toInt();
    final dueLabel = milestone.dueDate == null
        ? 'No due date'
        : 'Due ${DateFormat.yMMMd().format(milestone.dueDate!)}';
    final closed = milestone.isClosed;

    return Material(
      color: AppColors.white,
      borderRadius: AppRadius.mdBorderRadius,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdBorderRadius,
        child: Container(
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
                    color: closed
                        ? AppColors.outline
                        : AppColors.primaryContainer,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(AppRadius.md),
                      bottomLeft: Radius.circular(AppRadius.md),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.sm,
                      AppSpacing.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                milestone.title,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.headingTextColor,
                                  fontSize: 15,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (closed)
                              Container(
                                margin: const EdgeInsets.only(left: 8),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceContainerHigh,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'Closed',
                                  style: AppTextStyles.caption.copyWith(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.mutedTextColor,
                                  ),
                                ),
                              ),
                            if (canManage)
                              PopupMenuButton<String>(
                                icon: const Icon(
                                  Icons.more_vert,
                                  size: 20,
                                  color: AppColors.onSurfaceVariant,
                                ),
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
                                    child: Text('Edit'),
                                  ),
                                  if (closed)
                                    const PopupMenuItem(
                                      value: 'reopen',
                                      child: Text('Reopen'),
                                    )
                                  else
                                    const PopupMenuItem(
                                      value: 'close',
                                      child: Text('Close'),
                                    ),
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Text(
                                      'Delete',
                                      style: TextStyle(color: AppColors.error),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          dueLabel,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.mutedTextColor,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: milestone.progress.clamp(0.0, 1.0),
                                  minHeight: 6,
                                  backgroundColor: AppColors.outlineVariant,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    closed
                                        ? AppColors.outline
                                        : AppColors.primaryContainer,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              '$percent%',
                              style: AppTextStyles.caption.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryContainer,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${milestone.closedIssueCount}/${milestone.totalIssueCount} issues completed',
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 12,
                            color: AppColors.mutedTextColor,
                          ),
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
}

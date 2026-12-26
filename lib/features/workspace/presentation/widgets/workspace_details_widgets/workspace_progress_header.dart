import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:material_ui/material_ui.dart';

/// Compact progress + milestone strip for the workspace teams screen.
class WorkspaceProgressHeader extends StatelessWidget {
  final double progress;
  final String milestoneName;
  final int remainingTasks;
  final VoidCallback? onViewAll;
  final bool hasMilestone;
  final bool isOverdue;

  const WorkspaceProgressHeader({
    super.key,
    this.progress = 0,
    this.milestoneName = 'No active milestone',
    this.remainingTasks = 0,
    this.onViewAll,
    this.hasMilestone = false,
    this.isOverdue = false,
  });

  @override
  Widget build(BuildContext context) {
    final percentInt = (progress * 100).clamp(0, 100).toInt();
    final accent = isOverdue ? AppColors.warning : AppColors.accentOf(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.cardOf(context),
          borderRadius: AppRadius.mdBorderRadius,
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    hasMilestone
                        ? (isOverdue
                              ? 'OVERDUE MILESTONE'
                              : 'CURRENT MILESTONE')
                        : 'MILESTONES',
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: isOverdue
                          ? AppColors.onWarningContainer
                          : AppColors.mutedOf(context),
                    ),
                  ),
                ),
                if (onViewAll != null)
                  TextButton.icon(
                    key: const Key('entry-workspace-milestones'),
                    onPressed: onViewAll,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.flag_outlined, size: 16),
                    label: Text(
                      'Milestones',
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    hasMilestone ? milestoneName : 'No active milestone',
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.headingOf(context),
                      fontSize: 15,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (hasMilestone) ...[
                  const SizedBox(width: 8),
                  Text(
                    '$percentInt%',
                    style: AppTextStyles.caption.copyWith(
                      fontWeight: FontWeight.w800,
                      color: accent,
                      fontSize: 14,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: hasMilestone ? progress.clamp(0.0, 1.0) : 0,
                minHeight: 6,
                backgroundColor: AppColors.outlineVariant,
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              hasMilestone
                  ? (isOverdue
                        ? (remainingTasks > 0
                              ? 'Past due · $remainingTasks open issues remaining'
                              : 'Past due · all linked issues completed')
                        : (remainingTasks > 0
                              ? '$remainingTasks open issues remaining'
                              : 'All linked issues completed'))
                  : 'Create or open a milestone to track release progress',
              style: AppTextStyles.caption.copyWith(
                fontSize: 12,
                color: isOverdue
                    ? AppColors.onWarningContainer
                    : AppColors.mutedOf(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

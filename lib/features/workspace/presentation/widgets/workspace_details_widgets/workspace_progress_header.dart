import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:material_ui/material_ui.dart';

/// Compact progress + milestone strip for the workspace teams screen.
class WorkspaceProgressHeader extends StatelessWidget {
  final double progress;
  final String milestoneName;
  final int remainingTasks;

  /// Total linked issues (open + closed). When 0, copy avoids "all completed".
  final int linkedTaskCount;
  final VoidCallback? onViewAll;
  final bool hasMilestone;
  final bool isOverdue;

  const WorkspaceProgressHeader({
    super.key,
    this.progress = 0,
    this.milestoneName = 'No active milestone',
    this.remainingTasks = 0,
    this.linkedTaskCount = 0,
    this.onViewAll,
    this.hasMilestone = false,
    this.isOverdue = false,
  });

  @override
  Widget build(BuildContext context) {
    final percentInt = (progress * 100).clamp(0, 100).toInt();
    final accent = isOverdue ? AppColors.warningOf(context) : AppColors.accentOf(context);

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
          border: Border.all(color: AppColors.borderOf(context)),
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
                    style: AppTextStyles.captionSmall.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: isOverdue
                          ? AppColors.warningOf(context)
                          : AppColors.mutedOf(context),
                    ),
                  ),
                ),
                if (onViewAll != null)
                  TextButton.icon(
                    key: Key('entry-workspace-milestones'),
                    onPressed: onViewAll,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.accentOf(context),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: Icon(Icons.flag_outlined, size: 16),
                    label: Text(
                      'Milestones',
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.accentOf(context),
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    hasMilestone ? milestoneName : 'No active milestone',
                    style: AppTextStyles.bodyCompactMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.headingOf(context),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (hasMilestone && linkedTaskCount > 0) ...[
                  const SizedBox(width: 8),
                  Text(
                    '$percentInt%',
                    style: AppTextStyles.bodyCompact.copyWith(
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: hasMilestone && linkedTaskCount > 0
                    ? progress.clamp(0.0, 1.0)
                    : 0,
                minHeight: 6,
                backgroundColor: AppColors.borderOf(context),
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              hasMilestone
                  ? _milestoneSubtitle(
                      isOverdue: isOverdue,
                      remainingTasks: remainingTasks,
                      linkedTaskCount: linkedTaskCount,
                    )
                  : 'Create or open a milestone to track release progress',
              style: AppTextStyles.captionSmall.copyWith(
                color: isOverdue
                    ? AppColors.warningOf(context)
                    : AppColors.mutedOf(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _milestoneSubtitle({
    required bool isOverdue,
    required int remainingTasks,
    required int linkedTaskCount,
  }) {
    if (linkedTaskCount <= 0) {
      return isOverdue
          ? 'Past due · No linked tasks yet'
          : 'No linked tasks yet';
    }
    if (isOverdue) {
      return remainingTasks > 0
          ? 'Past due · $remainingTasks open issues remaining'
          : 'Past due · all linked issues completed';
    }
    return remainingTasks > 0
        ? '$remainingTasks open issues remaining'
        : 'All linked issues completed';
  }
}

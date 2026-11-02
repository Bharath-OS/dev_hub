import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:flutter/material.dart';

/// Compact progress + milestone strip for the workspace teams screen.
class WorkspaceProgressHeader extends StatelessWidget {
  final double progress;
  final String milestoneName;
  final int remainingTasks;
  final VoidCallback? onTap;
  final bool hasMilestone;

  const WorkspaceProgressHeader({
    super.key,
    this.progress = 0,
    this.milestoneName = 'No active milestone',
    this.remainingTasks = 0,
    this.onTap,
    this.hasMilestone = false,
  });

  @override
  Widget build(BuildContext context) {
    final percentInt = (progress * 100).clamp(0, 100).toInt();

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Material(
        color: AppColors.white,
        borderRadius: AppRadius.mdBorderRadius,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.mdBorderRadius,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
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
                        hasMilestone ? milestoneName : 'No active milestone',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.headingTextColor,
                          fontSize: 14,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (hasMilestone)
                      Text(
                        '$percentInt%',
                        style: AppTextStyles.caption.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryContainer,
                          fontSize: 13,
                        ),
                      )
                    else
                      Text(
                        'View',
                        style: AppTextStyles.caption.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryContainer,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: hasMilestone ? progress.clamp(0.0, 1.0) : 0,
                    minHeight: 6,
                    backgroundColor: AppColors.outlineVariant,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.primaryContainer,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  hasMilestone
                      ? (remainingTasks > 0
                          ? '$remainingTasks open issues remaining'
                          : 'All linked issues completed')
                      : 'Tap to manage milestones',
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 12,
                    color: AppColors.mutedTextColor,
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

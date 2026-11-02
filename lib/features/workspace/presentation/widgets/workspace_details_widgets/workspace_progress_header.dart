import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:flutter/material.dart';

/// Compact progress + milestone strip for the workspace teams screen.
class WorkspaceProgressHeader extends StatelessWidget {
  final double progress;
  final String milestoneName;
  final int remainingTasks;

  const WorkspaceProgressHeader({
    super.key,
    this.progress = 0.65,
    this.milestoneName = 'MVP Release',
    this.remainingTasks = 0,
  });

  @override
  Widget build(BuildContext context) {
    final percentInt = (progress * 100).clamp(0, 100).toInt();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.white,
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
                  milestoneName,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.headingTextColor,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '$percentInt%',
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryContainer,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: AppColors.outlineVariant,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.primaryContainer,
              ),
            ),
          ),
          if (remainingTasks > 0) ...[
            const SizedBox(height: 6),
            Text(
              '$remainingTasks tasks remaining',
              style: AppTextStyles.caption.copyWith(
                fontSize: 12,
                color: AppColors.mutedTextColor,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

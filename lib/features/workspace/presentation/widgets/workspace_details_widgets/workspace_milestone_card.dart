import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:material_ui/material_ui.dart';

class WorkspaceMilestoneCard extends StatelessWidget {
  final String milestoneName;
  final String dueDate;
  final double progress;
  final VoidCallback? onViewDetails;

  const WorkspaceMilestoneCard({
    super.key,
    this.milestoneName = 'MVP Release',
    this.dueDate = 'Aug 15, 2026',
    this.progress = 0,
    this.onViewDetails,
  });

  @override
  Widget build(BuildContext context) {
    final percentInt = (progress * 100).toInt();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: AppRadius.lgBorderRadius,
        border: Border.all(color: AppColors.borderOf(context)),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadowSubtle,
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppSpacing.paddingCard),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Dot + ACTIVE MILESTONE & Due date
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: AppColors.successOf(context),
                  shape: BoxShape.circle,
                ),
              ),
              SizedBox(width: 6),
              Text(
                'ACTIVE MILESTONE',
                style: AppTextStyles.caption.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: AppColors.mutedOf(context),
                ),
              ),
              Spacer(),
              Icon(
                Icons.calendar_today_outlined,
                size: 13,
                color: AppColors.mutedOf(context),
              ),
              SizedBox(width: 4),
              Text(
                'Due: $dueDate',
                style: AppTextStyles.caption.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.mutedOf(context),
                ),
              ),
            ],
          ),
          SizedBox(height: AppSpacing.sm + 4),

          // Milestone Title & Progress %
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                milestoneName,
                style: AppTextStyles.title.copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.headingOf(context),
                ),
              ),
              Text(
                '$percentInt%',
                style: AppTextStyles.bodyMedium.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.headingOf(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: AppColors.borderOf(context).withValues(alpha: 0.5),
              valueColor: AlwaysStoppedAnimation<Color>(
                AppColors.primaryTextOf(context),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Action Button: View milestone details
          GestureDetector(
            onTap: onViewDetails,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                vertical: 12,
                horizontal: AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: AppColors.pillOf(context),
                borderRadius: AppRadius.mdBorderRadius,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'View milestone details',
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accentOf(context),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: AppColors.accentOf(context),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

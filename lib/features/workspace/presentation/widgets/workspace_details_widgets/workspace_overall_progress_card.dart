import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/workspace/domain/workspace_task_progress.dart';
import 'package:material_ui/material_ui.dart';

class WorkspaceOverallProgressCard extends StatelessWidget {
  final WorkspaceTaskProgress progress;

  const WorkspaceOverallProgressCard({
    super.key,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final percentInt = progress.percentDisplay;
    final barValue = progress.hasTasks ? progress.ratio.clamp(0.0, 1.0) : 0.0;

    return Semantics(
      label: progress.hasTasks
          ? 'Overall workspace progress $percentInt percent. ${progress.summaryLabel}'
          : 'No workspace tasks yet',
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: AppColors.overviewGradient,
          borderRadius: AppRadius.lgBorderRadius,
          boxShadow: [
            BoxShadow(
              color: AppColors.overviewGradientStart.withValues(alpha: 0.3),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Task progress',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.onPrimaryFillOf(context).withValues(alpha: 0.88),
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            if (!progress.hasTasks) ...[
              Text(
                'No tasks yet',
                style: AppTextStyles.display.copyWith(
                  color: AppColors.onPrimaryFillOf(context),
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                progress.weightedDetailLabel,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.onPrimaryFillOf(context).withValues(alpha: 0.85),
                  fontSize: 13,
                ),
              ),
            ] else ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '$percentInt',
                    style: AppTextStyles.display.copyWith(
                      color: AppColors.onPrimaryFillOf(context),
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.0,
                    ),
                  ),
                  Text(
                    '%',
                    style: AppTextStyles.title.copyWith(
                      color: AppColors.onPrimaryFillOf(context),
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                progress.summaryLabel,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.onPrimaryFillOf(context).withValues(alpha: 0.9),
                  fontSize: 13,
                ),
              ),
              if (progress.inReviewCount > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    progress.weightedDetailLabel,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.onPrimaryFillOf(context).withValues(alpha: 0.75),
                      fontSize: 11,
                    ),
                  ),
                ),
            ],
            SizedBox(height: AppSpacing.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: barValue,
                minHeight: 8,
                backgroundColor: AppColors.cardOf(context).withValues(alpha: 0.25),
                valueColor: AlwaysStoppedAnimation<Color>(
                  theme.brightness == Brightness.dark
                      ? AppColors.white.withValues(alpha: 0.95)
                      : AppColors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
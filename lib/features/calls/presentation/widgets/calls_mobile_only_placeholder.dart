import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:material_ui/material_ui.dart';

/// Shown on Flutter web where Agora RTC is not supported.
class CallsMobileOnlyPlaceholder extends StatelessWidget {
  const CallsMobileOnlyPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Calls',
                style: AppTextStyles.title.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.headingOf(context),
                ),
              ),
              const Spacer(),
              Icon(
                Icons.phone_iphone_outlined,
                size: 56,
                color: AppColors.mutedOf(context),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Calls are available in the mobile app',
                textAlign: TextAlign.center,
                style: AppTextStyles.title.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.headingOf(context),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Install DevHub on Android to start voice and video calls with your team.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.mutedOf(context),
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

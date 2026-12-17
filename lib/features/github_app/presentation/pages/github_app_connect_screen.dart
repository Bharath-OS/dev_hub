import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/github_app/presentation/widgets/github_app_status_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class GitHubAppConnectScreen extends ConsumerWidget {
  final String workspaceId;
  final String? setupAction;
  final String? errorMessage;

  const GitHubAppConnectScreen({
    super.key,
    required this.workspaceId,
    this.setupAction,
    this.errorMessage,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.onSurface,
        title: Text(
          'GitHub App',
          style: AppTextStyles.title.copyWith(color: AppColors.headingTextColor),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            if (setupAction == 'request')
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Text(
                  'Your install request was sent. Ask your organization admin to approve Dev Hub.',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.onInfoContainer,
                  ),
                ),
              ),
            if (errorMessage != null && errorMessage!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Text(
                  errorMessage!,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.onErrorContainer,
                  ),
                ),
              ),
            GitHubAppStatusCard(workspaceId: workspaceId),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Partial repository access',
              style: AppTextStyles.title.copyWith(
                color: AppColors.headingTextColor,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'If you chose “Only select repositories” on GitHub, link teams only to repos listed after you refresh. Use “Grant access” to add repos in GitHub settings.',
              style: AppTextStyles.body.copyWith(color: AppColors.mutedTextColor),
            ),
          ],
        ),
      ),
    );
  }
}
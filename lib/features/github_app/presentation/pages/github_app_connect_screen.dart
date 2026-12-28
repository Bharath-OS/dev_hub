import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/github_app/domain/github_app_setup_error_messages.dart';
import 'package:dev_hub/features/github_app/presentation/providers/github_app_providers.dart';
import 'package:dev_hub/features/github_app/presentation/widgets/github_app_status_card.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class GitHubAppConnectScreen extends ConsumerStatefulWidget {
  final String workspaceId;
  final String? setupAction;

  /// Setup-callback `error` query value (short code). Never display raw.
  final String? errorMessage;

  const GitHubAppConnectScreen({
    super.key,
    required this.workspaceId,
    this.setupAction,
    this.errorMessage,
  });

  @override
  ConsumerState<GitHubAppConnectScreen> createState() =>
      _GitHubAppConnectScreenState();
}

class _GitHubAppConnectScreenState extends ConsumerState<GitHubAppConnectScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!kIsWeb || state != AppLifecycleState.resumed) return;
    ref.read(githubAppActionsProvider.notifier).refresh(widget.workspaceId);
  }

  @override
  Widget build(BuildContext context) {
    final setupErrorCopy = mapGitHubAppSetupErrorCode(widget.errorMessage);
    return Scaffold(
      backgroundColor: AppColors.pageOf(context),
      appBar: AppBar(
        backgroundColor: AppColors.cardOf(context),
        foregroundColor: AppColors.headingOf(context),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () =>
              context.popOrGo(AppRoutePaths.workspace(widget.workspaceId)),
        ),
        title: Text(
          'GitHub App',
          style: AppTextStyles.title.copyWith(
            color: AppColors.headingOf(context),
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            if (kIsWeb)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Material(
                  color: AppColors.infoContainerOf(context),
                  borderRadius: AppRadius.mdBorderRadius,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Text(
                      'On web, GitHub cannot return to the app automatically after install. '
                      'When you are done on GitHub, come back to this tab and tap Refresh status.',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.onInfoContainerOf(context),
                      ),
                    ),
                  ),
                ),
              ),
            if (widget.setupAction == 'request')
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Text(
                  'Your install request was sent. Ask your organization admin to approve Dev Hub.',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.mutedOf(context),
                  ),
                ),
              ),
            if (setupErrorCopy.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Text(
                  setupErrorCopy,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.errorOf(context),
                  ),
                ),
              ),
            GitHubAppStatusCard(workspaceId: widget.workspaceId),
            SizedBox(height: AppSpacing.lg),
            Text(
              'Partial repository access',
              style: AppTextStyles.title.copyWith(
                color: AppColors.headingOf(context),
                fontSize: 16,
              ),
            ),
            SizedBox(height: AppSpacing.xs),
            Text(
              'If you chose “Only select repositories” on GitHub, link teams only to repos listed after you refresh. Use “Grant access” to add repos in GitHub settings.',
              style: AppTextStyles.body.copyWith(
                color: AppColors.mutedOf(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

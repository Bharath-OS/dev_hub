import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/utils/safe_launch_url.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/features/github_app/data/datasource/github_app_callable_errors.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/presentation/providers/github_app_providers.dart';
import 'package:dev_hub/shared/presentation/widgets/primary_button.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class GitHubAppStatusCard extends ConsumerWidget {
  final String workspaceId;
  final bool compact;

  const GitHubAppStatusCard({
    super.key,
    required this.workspaceId,
    this.compact = false,
  });

  String _title(GitHubAppInstallationEntity installation) {
    switch (installation.status) {
      case GitHubAppInstallationStatus.notConnected:
        return 'GitHub App not linked to this workspace';
      case GitHubAppInstallationStatus.pendingApproval:
        return 'Waiting for organization approval';
      case GitHubAppInstallationStatus.suspended:
        return 'GitHub App suspended';
      case GitHubAppInstallationStatus.disconnected:
        return 'GitHub App disconnected';
      case GitHubAppInstallationStatus.pendingNewPermissions:
        return 'New GitHub permissions required';
      case GitHubAppInstallationStatus.active:
        return 'Dev Hub GitHub App connected';
    }
  }

  String _body(GitHubAppInstallationEntity installation) {
    switch (installation.status) {
      case GitHubAppInstallationStatus.notConnected:
        return 'If Dev Hub is already installed on GitHub for this organization, tap Refresh status to link it. Otherwise tap Connect GitHub App.';
      case GitHubAppInstallationStatus.pendingApproval:
        return 'An organization admin must approve Dev Hub before webhooks and task sync can run.';
      case GitHubAppInstallationStatus.suspended:
        return 'The installation was suspended on GitHub. Re-enable it in GitHub settings, then tap Refresh status.';
      case GitHubAppInstallationStatus.disconnected:
        return 'Reconnect the GitHub App to restore automatic issue and PR updates.';
      case GitHubAppInstallationStatus.pendingNewPermissions:
        return 'Accept the updated permissions in GitHub to continue syncing tasks.';
      case GitHubAppInstallationStatus.active:
        final login = installation.accountLogin;
        if (login.isEmpty) {
          return 'Task sync is enabled for repositories granted to this installation.';
        }
        return 'Installed on $login. Task sync runs for accessible repositories.';
    }
  }

  Color _accentForStatus(
    BuildContext context,
    GitHubAppInstallationStatus status,
  ) {
    switch (status) {
      case GitHubAppInstallationStatus.active:
        return AppColors.successOf(context);
      case GitHubAppInstallationStatus.pendingApproval:
      case GitHubAppInstallationStatus.pendingNewPermissions:
        return AppColors.infoOf(context);
      case GitHubAppInstallationStatus.suspended:
      case GitHubAppInstallationStatus.disconnected:
        return AppColors.warningOf(context);
      case GitHubAppInstallationStatus.notConnected:
        return AppColors.mutedOf(context);
    }
  }

  Future<void> _openInstall(BuildContext context, WidgetRef ref) async {
    final url = await ref
        .read(githubAppActionsProvider.notifier)
        .prepareInstall(workspaceId);
    if (!context.mounted) return;
    if (url == null || url.isEmpty) {
      final error = ref.read(githubAppActionsProvider).error;
      if (error != null) {
        showAppError(
          context,
          null,
          message: githubAppErrorMessage(error),
        );
      } else {
        showAppError(
          context,
          null,
          message:
              'Could not start GitHub App setup. Only workspace admins can connect it.',
        );
      }
      return;
    }
    final opened = await safeLaunchUrl(
      context,
      url,
      errorMessage: 'Could not open GitHub',
    );
    if (!opened || !context.mounted) return;
    if (kIsWeb) {
      showAppFeedback(
        context,
        'After you finish on GitHub, return here and tap Refresh status.',
      );
    }
  }

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    // Capture before await so errors still surface if this card unmounts.
    final rootMessenger = ScaffoldMessenger.maybeOf(context);
    final error = await ref
        .read(githubAppActionsProvider.notifier)
        .refresh(workspaceId);

    if (error == null || error.isEmpty) {
      if (!context.mounted) return;
      final route = ModalRoute.of(context);
      final isCurrent = route == null || route.isCurrent;
      // Success is visible on the status card — only toast when still current.
      if (!isCurrent) return;
      showAppSuccess(context, 'GitHub App status refreshed');
      return;
    }

    // Errors must still surface even if the card unmounted mid-refresh.
    final messenger =
        rootMessenger ??
        (context.mounted ? ScaffoldMessenger.maybeOf(context) : null);
    if (messenger == null || !messenger.mounted) return;
    showAppFeedback(
      messenger.context,
      githubAppErrorMessage(error),
      kind: AppSnackKind.error,
      messenger: messenger,
    );
  }

  Future<void> _openInstallationSettings(
    BuildContext context,
    GitHubAppInstallationEntity installation,
  ) async {
    final id = installation.installationId;
    if (id == null) {
      if (context.mounted) {
        showAppError(context, null, message: 'Could not open GitHub');
      }
      return;
    }
    await safeLaunchUrl(
      context,
      'https://github.com/settings/installations/$id',
      errorMessage: 'Could not open GitHub',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncInstallation = ref.watch(
      githubAppInstallationProvider(workspaceId),
    );
    final awaitingInstall = ref.watch(githubAppAwaitingInstallProvider);
    final installation =
        asyncInstallation.value ?? const GitHubAppInstallationEntity();

    if (installation.isConnectedForSync && awaitingInstall) {
      Future.microtask(
        () => ref.read(githubAppAwaitingInstallProvider.notifier).clear(),
      );
    }

    final isLoading = ref.watch(githubAppActionsProvider).isLoading;
    final streamLoading =
        asyncInstallation.isLoading && !asyncInstallation.hasValue;

    final showConnect =
        installation.status == GitHubAppInstallationStatus.notConnected ||
        installation.status == GitHubAppInstallationStatus.disconnected;
    final showRefresh = true;
    final showGrantAccess =
        installation.installationId != null &&
        installation.repositorySelection == 'selected';
    final showAcceptPermissions =
        installation.status ==
            GitHubAppInstallationStatus.pendingNewPermissions &&
        installation.installationId != null;

    final padding = compact ? AppSpacing.md : AppSpacing.lg;
    final accent = _accentForStatus(context, installation.status);

    return Card(
      color: AppColors.cardOf(context),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.mdBorderRadius,
        side: BorderSide(color: AppColors.borderOf(context)),
      ),
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (streamLoading)
              const Padding(
                padding: EdgeInsets.only(bottom: AppSpacing.sm),
                child: LinearProgressIndicator(),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Icon(Icons.circle, size: 8, color: accent),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    _title(installation),
                    style: AppTextStyles.title.copyWith(
                      color: AppColors.headingOf(context),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              _body(installation),
              style: AppTextStyles.body.copyWith(
                color: AppColors.mutedOf(context),
              ),
            ),
            if (awaitingInstall &&
                installation.status ==
                    GitHubAppInstallationStatus.notConnected) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Finish install on GitHub, then tap Refresh status to link this workspace.',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.onInfoContainerOf(context),
                ),
              ),
            ],
            // Always leave space before actions so body text never overlaps
            // Refresh/Connect buttons (compact previously skipped this gap).
            const SizedBox(height: AppSpacing.md),
            LayoutBuilder(
              builder: (context, constraints) {
                final useShortLabels = constraints.maxWidth < 340;
                final connectLabel = useShortLabels
                    ? 'Connect'
                    : (kIsWeb
                          ? 'Open GitHub to connect'
                          : 'Connect GitHub App');
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (showConnect) ...[
                      PrimaryButton(
                        text: connectLabel,
                        onPressed: isLoading
                            ? null
                            : () => _openInstall(context, ref),
                        isLoading: isLoading,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if (showRefresh) ...[
                      OutlinedButton(
                        key: const Key('github-app-refresh-status'),
                        onPressed: isLoading
                            ? null
                            : () => _refresh(context, ref),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.linkOf(context),
                          side: BorderSide(color: AppColors.linkOf(context)),
                          minimumSize: const Size.fromHeight(44),
                        ),
                        child: isLoading
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.linkOf(context),
                                ),
                              )
                            : Text(
                                'Refresh status',
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.linkOf(context),
                                ),
                              ),
                      ),
                      if (showAcceptPermissions || showGrantAccess)
                        const SizedBox(height: AppSpacing.sm),
                    ],
                    if (showAcceptPermissions)
                      TextButton(
                        onPressed: isLoading
                            ? null
                            : () => _openInstallationSettings(
                                context,
                                installation,
                              ),
                        child: Text(
                          'Accept permissions on GitHub',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.infoOf(context),
                          ),
                        ),
                      ),
                    if (showGrantAccess)
                      TextButton(
                        onPressed: isLoading
                            ? null
                            : () => _openInstallationSettings(
                                context,
                                installation,
                              ),
                        child: Text(
                          useShortLabels
                              ? 'Grant repo access'
                              : "Don't see your repo? Grant access",
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.infoOf(context),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

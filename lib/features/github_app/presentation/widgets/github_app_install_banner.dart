import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/utils/safe_launch_url.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/features/github_app/data/datasource/github_app_callable_errors.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/presentation/providers/github_app_providers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// One-line GitHub App install status for the workspace repository.
class GitHubAppInstallBanner extends ConsumerWidget {
  final String workspaceId;
  final String repositoryName;
  final bool canManage;

  const GitHubAppInstallBanner({
    super.key,
    required this.workspaceId,
    required this.repositoryName,
    required this.canManage,
  });

  String get _repoLabel {
    final repo = repositoryName.trim();
    if (repo.isEmpty) return 'this repository';
    if (repo.startsWith('http')) return repo;
    return repo;
  }

  bool _installedOnRepo(GitHubAppInstallationEntity installation) {
    if (repositoryName.trim().isEmpty) return false;
    return installation.canAccessRepository(fullName: repositoryName);
  }

  String _sentence(GitHubAppInstallationEntity installation) {
    final repo = _repoLabel;
    switch (installation.status) {
      case GitHubAppInstallationStatus.pendingApproval:
        return 'GitHub App is not ready on $repo until the organization approves it.';
      case GitHubAppInstallationStatus.suspended:
        return 'GitHub App is not ready on $repo because it is suspended.';
      case GitHubAppInstallationStatus.pendingNewPermissions:
        return 'GitHub App is not ready on $repo until permissions are accepted.';
      case GitHubAppInstallationStatus.active:
      case GitHubAppInstallationStatus.notConnected:
      case GitHubAppInstallationStatus.disconnected:
        if (_installedOnRepo(installation)) {
          return 'GitHub App is installed on $repo.';
        }
        return 'GitHub App is not installed on $repo.';
    }
  }

  bool _showConnect(GitHubAppInstallationEntity installation) {
    if (!canManage || _installedOnRepo(installation)) return false;
    return installation.status == GitHubAppInstallationStatus.notConnected ||
        installation.status == GitHubAppInstallationStatus.disconnected ||
        installation.status == GitHubAppInstallationStatus.active;
  }

  Future<void> _openInstall(BuildContext context, WidgetRef ref) async {
    final url = await ref
        .read(githubAppActionsProvider.notifier)
        .prepareInstall(workspaceId);
    if (!context.mounted) return;
    if (url == null || url.isEmpty) {
      final error = ref.read(githubAppActionsProvider).error;
      if (error != null) {
        showAppError(context, null, message: githubAppErrorMessage(error));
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
    final rootMessenger = ScaffoldMessenger.maybeOf(context);
    final error = await ref
        .read(githubAppActionsProvider.notifier)
        .refresh(workspaceId);

    if (error == null || error.isEmpty) {
      if (!context.mounted) return;
      final route = ModalRoute.of(context);
      final isCurrent = route == null || route.isCurrent;
      if (!isCurrent) return;
      showAppSuccess(context, 'GitHub App status refreshed');
      return;
    }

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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncInstallation = ref.watch(
      githubAppInstallationProvider(workspaceId),
    );
    final awaitingInstall = ref.watch(githubAppAwaitingInstallProvider);
    final installation =
        asyncInstallation.value ?? const GitHubAppInstallationEntity();
    final installed = _installedOnRepo(installation);

    if (installed && awaitingInstall) {
      Future.microtask(
        () => ref.read(githubAppAwaitingInstallProvider.notifier).clear(),
      );
    }

    final isLoading = ref.watch(githubAppActionsProvider).isLoading;
    final showConnect = _showConnect(installation);
    final accent = installed
        ? AppColors.successOf(context)
        : AppColors.mutedOf(context);

    return Material(
      key: const Key('github-app-install-banner'),
      color: AppColors.cardOf(context),
      borderRadius: AppRadius.mdBorderRadius,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.xs,
          AppSpacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.circle, size: 8, color: accent),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    _sentence(installation),
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.headingOf(context),
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (showConnect)
                  TextButton(
                    key: const Key('github-app-banner-connect'),
                    onPressed: isLoading
                        ? null
                        : () => _openInstall(context, ref),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'Connect',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.linkOf(context),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                IconButton(
                  key: const Key('github-app-refresh-status'),
                  tooltip: 'Refresh status',
                  visualDensity: VisualDensity.compact,
                  onPressed: isLoading ? null : () => _refresh(context, ref),
                  icon: isLoading
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.linkOf(context),
                          ),
                        )
                      : Icon(
                          Icons.refresh_rounded,
                          size: 20,
                          color: AppColors.linkOf(context),
                        ),
                ),
              ],
            ),
            if (awaitingInstall && !installed)
              Padding(
                padding: const EdgeInsets.only(
                  left: 16,
                  right: AppSpacing.sm,
                  bottom: AppSpacing.xs,
                ),
                child: Text(
                  'Finish install on GitHub, then tap refresh.',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.mutedOf(context),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

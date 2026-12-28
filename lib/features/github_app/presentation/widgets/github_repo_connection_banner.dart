import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/features/github_app/data/datasource/github_app_callable_errors.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/presentation/providers/github_app_providers.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class GitHubRepoConnectionBanner extends ConsumerWidget {
  final TeamEntity team;

  const GitHubRepoConnectionBanner({super.key, required this.team});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final installationAsync = ref.watch(
      githubAppInstallationProvider(team.workspaceId),
    );
    final installation =
        installationAsync.value ?? const GitHubAppInstallationEntity();

    final connection = team.githubRepoConnectionStatus;

    final repoAccessible = installation.canAccessRepository(
      fullName: team.githubRepoFullName,
      repoId: team.githubRepoId,
    );

    String? message;
    VoidCallback? action;
    String actionLabel = 'Reconnect';
    Color bg = AppColors.warningContainerOf(context);
    Color fg = AppColors.onWarningContainerOf(context);

    if (installation.status ==
        GitHubAppInstallationStatus.pendingNewPermissions) {
      message = 'Accept updated GitHub App permissions to resume task sync.';
      action = () => context.openGitHubAppSettings(team.workspaceId);
      actionLabel = 'Review permissions';
      bg = AppColors.infoContainerOf(context);
      fg = AppColors.onInfoContainerOf(context);
    } else if (installation.status ==
        GitHubAppInstallationStatus.pendingApproval) {
      message = 'Ask your organization admin to approve Dev Hub on GitHub.';
      bg = AppColors.infoContainerOf(context);
      fg = AppColors.onInfoContainerOf(context);
    } else if (connection == GitHubRepoConnectionStatus.disconnected ||
        connection == GitHubRepoConnectionStatus.noAccess ||
        !repoAccessible) {
      message =
          'Repository disconnected — reconnect the GitHub App or grant access.';
      action = () => context.openGitHubAppSettings(team.workspaceId);
    } else if (installation.status ==
            GitHubAppInstallationStatus.notConnected ||
        installation.status == GitHubAppInstallationStatus.disconnected) {
      message = 'GitHub App not connected — task sync is paused.';
      action = () => context.openGitHubAppSettings(team.workspaceId);
    }

    if (message == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        0,
      ),
      child: Material(
        color: bg,
        borderRadius: AppRadius.mdBorderRadius,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  message,
                  style: AppTextStyles.bodyMedium.copyWith(color: fg),
                ),
              ),
              if (action != null)
                Flexible(
                  child: TextButton(
                    onPressed: action,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      actionLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.linkOf(context),
                      ),
                    ),
                  ),
                ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Sync now',
                onPressed: () async {
                  final error = await ref
                      .read(githubAppActionsProvider.notifier)
                      .syncTeam(
                        workspaceId: team.workspaceId,
                        teamId: team.id.toString(),
                      );
                  if (!context.mounted) return;
                  if (error != null) {
                    showAppError(
                      context,
                      null,
                      message: githubAppErrorMessage(error),
                    );
                  }
                },
                icon: Icon(Icons.sync, color: AppColors.accentOf(context)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

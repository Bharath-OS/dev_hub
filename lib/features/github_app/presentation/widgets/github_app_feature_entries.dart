import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/presentation/providers/github_app_providers.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Labeled entry to connect or manage the workspace GitHub App install.
class GitHubAppConnectEntry extends ConsumerWidget {
  final String workspaceId;
  final bool dense;

  const GitHubAppConnectEntry({
    super.key,
    required this.workspaceId,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final installation =
        ref.watch(githubAppInstallationProvider(workspaceId)).value ??
        const GitHubAppInstallationEntity();
    final connected = installation.isConnectedForSync;
    final subtitle = connected
        ? (installation.accountLogin.isEmpty
              ? 'Connected — manage permissions and repos'
              : 'Connected to ${installation.accountLogin}')
        : 'Connect or refresh the Dev Hub GitHub App';

    return ListTile(
      dense: dense,
      contentPadding: dense
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      leading: Icon(Icons.hub_outlined, color: AppColors.accentOf(context)),
      title: Text(
        'GitHub App',
        style: AppTextStyles.bodyMedium.copyWith(
          color: AppColors.headingOf(context),
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: AppTextStyles.caption.copyWith(
          color: AppColors.mutedOf(context),
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Icon(Icons.chevron_right, color: AppColors.mutedOf(context)),
      onTap: () => context.openGitHubAppSettings(workspaceId),
    );
  }
}

/// Labeled entry for the team's linked GitHub repository / grant access.
class GitHubRepoLinkEntry extends StatelessWidget {
  final TeamEntity team;
  final bool dense;

  const GitHubRepoLinkEntry({
    super.key,
    required this.team,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final repo = team.githubRepoFullName.trim().isNotEmpty
        ? team.githubRepoFullName
        : 'No repository linked';
    final connected =
        team.githubRepoConnectionStatus == GitHubRepoConnectionStatus.connected;

    return ListTile(
      dense: dense,
      contentPadding: dense
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      leading: Icon(Icons.link_outlined, color: AppColors.accentOf(context)),
      title: Text(
        'Linked repository',
        style: AppTextStyles.bodyMedium.copyWith(
          color: AppColors.headingOf(context),
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        connected ? repo : '$repo — tap to reconnect',
        style: AppTextStyles.caption.copyWith(
          color: AppColors.mutedOf(context),
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Icon(Icons.chevron_right, color: AppColors.mutedOf(context)),
      onTap: () => context.openGitHubAppSettings(team.workspaceId),
    );
  }
}

/// Labeled entry to team issues / tasks (GitHub issues synced as tasks).
class GitHubIssuesEntry extends StatelessWidget {
  final TeamEntity team;
  final String githubUsername;
  final bool dense;

  const GitHubIssuesEntry({
    super.key,
    required this.team,
    required this.githubUsername,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: dense,
      contentPadding: dense
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      leading: Icon(Icons.checklist_outlined, color: AppColors.accentOf(context)),
      title: Text(
        'Issues & tasks',
        style: AppTextStyles.bodyMedium.copyWith(
          color: AppColors.headingOf(context),
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        'Create and track GitHub issues as team tasks',
        style: AppTextStyles.caption.copyWith(
          color: AppColors.mutedOf(context),
        ),
      ),
      trailing: Icon(Icons.chevron_right, color: AppColors.mutedOf(context)),
      onTap: () =>
          context.openTeamTasks(team: team, githubUsername: githubUsername),
    );
  }
}

/// Labeled entry to pull-request updates that appear in team chat.
class GitHubPullRequestsEntry extends StatelessWidget {
  final TeamEntity team;
  final bool dense;

  const GitHubPullRequestsEntry({
    super.key,
    required this.team,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: dense,
      contentPadding: dense
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      leading: Icon(Icons.merge_type_outlined, color: AppColors.accentOf(context)),
      title: Text(
        'Pull requests',
        style: AppTextStyles.bodyMedium.copyWith(
          color: AppColors.headingOf(context),
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        'Open, review, and merge updates in team chat',
        style: AppTextStyles.caption.copyWith(
          color: AppColors.mutedOf(context),
        ),
      ),
      trailing: Icon(Icons.chevron_right, color: AppColors.mutedOf(context)),
      onTap: () => context.openTeamChat(team: team),
    );
  }
}

/// Grouped GitHub feature shortcuts for team screens.
class GitHubTeamFeatureShortcuts extends StatelessWidget {
  final TeamEntity team;
  final String githubUsername;

  const GitHubTeamFeatureShortcuts({
    super.key,
    required this.team,
    required this.githubUsername,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: Text(
            'GitHub',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.mutedOf(context),
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ),
        Material(
          color: AppColors.cardOf(context),
          borderRadius: AppRadius.mdBorderRadius,
          child: Column(
            children: [
              GitHubAppConnectEntry(workspaceId: team.workspaceId, dense: true),
              Divider(height: 1, color: AppColors.borderOf(context)),
              GitHubRepoLinkEntry(team: team, dense: true),
              Divider(height: 1, color: AppColors.borderOf(context)),
              GitHubIssuesEntry(
                team: team,
                githubUsername: githubUsername,
                dense: true,
              ),
              Divider(height: 1, color: AppColors.borderOf(context)),
              GitHubPullRequestsEntry(team: team, dense: true),
            ],
          ),
        ),
      ],
    );
  }
}

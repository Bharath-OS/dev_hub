import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/layout/fab_scroll_padding.dart';
import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/features/teams_management/bloc/watch_teams_bloc/watch_team_bloc.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/team_card.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/teams_empty_state.dart';
import 'package:material_ui/material_ui.dart';

class WorkspaceTeamsTab extends StatelessWidget {
  final List<TeamEntity> teams;
  final WatchTeamState watchTeamState;

  const WorkspaceTeamsTab({
    super.key,
    required this.teams,
    required this.watchTeamState,
  });

  @override
  Widget build(BuildContext context) {
    if (watchTeamState is WatchTeamInitial ||
        watchTeamState is TeamsLoadingState) {
      return const Center(child: CircularProgressIndicator());
    }

    if (watchTeamState is WatchTeamsFailure) {
      final message = failureMessage(
        (watchTeamState as WatchTeamsFailure).message,
        fallback: 'Could not load teams. Please try again.',
      );
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 48,
                color: AppColors.error.withValues(alpha: 0.5),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Failed to load teams',
                style: AppTextStyles.title.copyWith(
                  color: AppColors.headingOf(context),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                message,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.mutedOf(context),
                  fontSize: 12,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    if (teams.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: TeamsEmptyState(),
      );
    }

    return GridView.builder(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        fabListBottomPadding(context),
      ),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: AppSpacing.sm + 4,
        mainAxisSpacing: AppSpacing.sm + 4,
        childAspectRatio: 1.15,
      ),
      itemCount: teams.length,
      itemBuilder: (context, index) {
        final team = teams[index];
        return TeamCard(
          team: team,
          numberOfTeams: teams.length,
          onTap: () {
            context.openTeamChat(team: team);
          },
        );
      },
    );
  }
}

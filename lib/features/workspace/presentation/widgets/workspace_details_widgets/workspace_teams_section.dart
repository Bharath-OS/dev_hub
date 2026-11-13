import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/teams_management/presentation/pages/team_chat_screen.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/team_card.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/teams_empty_state.dart';
import 'package:flutter/material.dart';

class WorkspaceTeamsSection extends StatelessWidget {
  final List<TeamEntity> teams;
  final WorkspaceEntity? workspace;
  final VoidCallback? onViewAll;
  final VoidCallback? onCreateTeam;

  const WorkspaceTeamsSection({
    super.key,
    required this.teams,
    this.workspace,
    this.onViewAll,
    this.onCreateTeam,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Teams',
              style: AppTextStyles.title.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.headingTextColor,
              ),
            ),
            if (teams.isNotEmpty)
              GestureDetector(
                onTap: onViewAll,
                child: Text(
                  'View All',
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.surfaceTint,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),

        // If no teams present, show empty state
        if (teams.isEmpty)
          const TeamsEmptyState()
        else
          // Grid of Team cards
          GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            itemCount: teams.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: AppSpacing.sm + 4,
              mainAxisSpacing: AppSpacing.sm + 4,
              childAspectRatio: 1.15,
            ),
            itemBuilder: (context, index) {
              final team = teams[index];
              return TeamCard(
                team: team,
                numberOfTeams: teams.length,
                workspace: workspace,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TeamChatScreen(
                        team: team,
                        workspace: workspace,
                      ),
                    ),
                  );
                },
              );
            },
          ),
      ],
    );
  }
}
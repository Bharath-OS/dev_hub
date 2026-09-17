import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/utils/show_alert_dialog.dart';
import 'package:dev_hub/features/teams_management/bloc/teams_bloc.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/teams_management/presentation/widgets/team_management_bottom_sheet.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class WorkspaceTeamsSection extends StatelessWidget {
  final List<TeamEntity> teams;
  final VoidCallback? onViewAll;
  final VoidCallback? onCreateTeam;

  const WorkspaceTeamsSection({
    super.key,
    required this.teams,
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
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: AppRadius.mdBorderRadius,
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.groups_outlined,
                  size: 36,
                  color: AppColors.mutedTextColor.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 8),
                Text(
                  'No teams created yet',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.headingTextColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Create teams to manage members and permissions',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.mutedTextColor,
                    fontSize: 12,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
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
            itemBuilder: (context, index) => _TeamCard(team: teams[index],numberOfTeams: teams.length,),
          ),
      ],
    );
  }
}

class _TeamCard extends StatelessWidget {
  final TeamEntity team;
  final int numberOfTeams;

  const _TeamCard({required this.team, required this.numberOfTeams});

  @override
  Widget build(BuildContext context) {
    const taskProgress = 0.0;
    final teamColor = Color(
      (team.name.hashCode & 0x00FFFFFF) | 0xFF000000,
    ).withValues(alpha: 0.85);

    final acronym = team.name.length >= 2
        ? team.name.substring(0, 2).toUpperCase()
        : team.name.toUpperCase();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppRadius.mdBorderRadius,
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Header: Acronym Avatar, Name, Member Count & Popup Menu
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: teamColor,
                  borderRadius: AppRadius.smBorderRadius,
                ),
                alignment: Alignment.center,
                child: Text(
                  acronym,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      team.name,
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.headingTextColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${team.memberCount} Members',
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 11,
                        color: AppColors.mutedTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(
                  Icons.more_vert,
                  size: 16,
                  color: AppColors.mutedTextColor,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                color: AppColors.white,
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadius.smBorderRadius,
                  side: const BorderSide(color: AppColors.border),
                ),
                onSelected: (option) async {
                  if (option == 'edit') {
                    await CustomBottomSheet.show(
                      context: context,
                      child: TeamManagementBottomSheet(
                        title: 'Update Team',
                        description: 'Edit the team details.',
                        orgName: team.orgName,
                        workspaceId: team.workspaceId,
                        repoFullName: team.githubRepoFullName,
                        isEditing: true,
                        team: team, currentTeamCount: 0,
                      ),
                    );
                  } else if (option == 'delete') {
                    final shouldDelete = await showAlertDialog(
                      context: context,
                      title: 'Delete Team',
                      description: 'Do you really want to delete the team?',
                    );
                    if (shouldDelete != null && shouldDelete) {
                      if (context.mounted) {
                        context.read<TeamsBloc>().add(
                              DeleteTeamEvent(
                                orgName: team.orgName,
                                teamSlug: team.githubTeamSlug,
                                workspaceId: team.workspaceId,
                                teamId: team.id, currentTeamCount: numberOfTeams,
                              ),
                            );
                      }
                    }
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'edit',
                    height: 36,
                    child: Row(
                      children: [
                        const Icon(
                          Icons.edit_outlined,
                          size: 14,
                          color: AppColors.headingTextColor,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Edit',
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 12,
                            color: AppColors.headingTextColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    height: 36,
                    child: Row(
                      children: [
                        const Icon(
                          Icons.delete_outline,
                          size: 14,
                          color: AppColors.error,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Delete',
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 12,
                            color: AppColors.error,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Tasks Progress section
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '0/0 Tasks',
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.mutedTextColor,
                    ),
                  ),
                  Text(
                    '0%',
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.headingTextColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: taskProgress,
                  minHeight: 5,
                  backgroundColor: AppColors.outlineVariant.withValues(alpha: 0.5),
                  valueColor: AlwaysStoppedAnimation<Color>(teamColor),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

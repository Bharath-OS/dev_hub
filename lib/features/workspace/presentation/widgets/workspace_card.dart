import 'package:dev_hub/core/utils/show_alert_dialog.dart';
import 'package:dev_hub/features/teams_management/params/team_params.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/pages/edit_workspace_content.dart';
import 'package:dev_hub/features/workspace/presentation/providers/workspace_card_stats_provider.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../bloc/workspace_action_bloc/workspace_action_bloc.dart';
import '../workspace_detail_screen.dart';

/// WhatsApp-style workspace row for the main Workspaces list.
class WorkspaceCard extends ConsumerWidget {
  final WorkspaceEntity workspace;
  final bool isActive;
  final double progress;
  final String dueDate;
  final String badgeText;
  final String userRole;
  final String userId;
  final String gitHubUsername;

  const WorkspaceCard({
    super.key,
    this.isActive = true,
    this.progress = 0.68,
    this.dueDate = 'Aug 15, 2026',
    this.badgeText = 'MVP Release',
    required this.workspace,
    required this.userRole,
    required this.userId,
    required this.gitHubUsername,
  });

  // Teams index membership by GitHub id in `member ids` (username = legacy).
  TeamParams get teamParams => TeamParams(
        workspaceId: workspace.id,
        memberId: userId,
        memberUsername: gitHubUsername,
      );

  String _initials(String name) {
    if (name.trim().isEmpty) return 'W';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(workspaceCardStatsProvider(teamParams));
    final liveStats = statsAsync.asData?.value;
    final teamCount = liveStats?.teamCount ?? workspace.numberOfTeams;

    final hasAvatar =
        workspace.avatarUrl != null && workspace.avatarUrl!.isNotEmpty;

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => WorkspaceDetailScreen(
              workspaceId: workspace.id,
              userId: userId,
              gitHubUsername: gitHubUsername,
            ),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 10,
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: AppColors.primaryContainer,
              backgroundImage: hasAvatar
                  ? NetworkImage(workspace.avatarUrl!)
                  : null,
              child: hasAvatar
                  ? null
                  : Text(
                      _initials(workspace.name),
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    workspace.name,
                    style: AppTextStyles.title.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.headingTextColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'No messages yet',
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 13,
                      color: AppColors.mutedTextColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$teamCount ${teamCount == 1 ? 'team' : 'teams'}',
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 12,
                    color: AppColors.mutedTextColor,
                  ),
                ),
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  iconSize: 18,
                  icon: const Icon(
                    Icons.more_vert,
                    size: 18,
                    color: AppColors.mutedTextColor,
                  ),
                  onSelected: (option) async {
                    if (option == 'edit') {
                      CustomBottomSheet.show(
                        context: context,
                        child: EditWorkspaceContent(workspace: workspace),
                      );
                    } else if (option == 'delete') {
                      final result = await showAlertDialog(
                        context: context,
                        title: 'Delete Workspace.',
                        description:
                            'Do you really want to delete the workspace permanently?\nBy deleting the workspace you will revoke the repository access of the members of the workspace.',
                      );
                      if (context.mounted && result == true) {
                        context.read<WorkspaceActionBloc>().add(
                          DeleteWorkspaceEvent(workspace),
                        );
                      }
                    } else if (option == 'leave_team') {
                      final result = await showAlertDialog(
                        context: context,
                        title: 'Leave Workspace',
                        description:
                            'Do you really want to leave from this workspace?',
                      );
                      if (context.mounted && result == true) {
                        context.read<WorkspaceActionBloc>().add(
                          LeaveFromTheWorkspaceEvent(
                            userId: userId,
                            userRole: userRole,
                            workspaceId: workspace.id,
                            repoName: workspace.repositoryName,
                            gitHubUsername: gitHubUsername,
                          ),
                        );
                      }
                    }
                  },
                  itemBuilder: (context) => [
                    if (userRole == 'member' || userRole == 'teamLead') ...[
                      const PopupMenuItem(
                        value: 'leave_team',
                        child: Text('leave team'),
                      ),
                    ] else ...[
                      const PopupMenuItem(value: 'edit', child: Text('Edit')),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text(
                          'Delete',
                          style: TextStyle(color: AppColors.error),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

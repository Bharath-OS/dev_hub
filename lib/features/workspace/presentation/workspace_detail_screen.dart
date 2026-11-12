import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/features/milestone/bloc/watch_milestones_bloc/watch_milestones_bloc.dart';
import 'package:dev_hub/features/milestone/presentation/milestone_list_screen.dart';
import 'package:dev_hub/features/task_management/providers/tasks_provider.dart';
import 'package:dev_hub/features/teams_management/bloc/teams_bloc.dart';
import 'package:dev_hub/features/teams_management/bloc/watch_teams_bloc/watch_team_bloc.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/teams_management/presentation/pages/team_chat_screen.dart';
import 'package:dev_hub/features/teams_management/presentation/widgets/team_management_bottom_sheet.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_action_bloc/workspace_action_bloc.dart'
    hide WorkspaceDisplayState;
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_detail_app_bar.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_group_list_tile.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_progress_header.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Workspace hub: slim progress + Announcements stub + teams list (WhatsApp Community).
class WorkspaceDetailScreen extends ConsumerStatefulWidget {
  final String workspaceId;
  final String userId;
  /// GitHub login — legacy fallback for older team `member ids` values.
  final String gitHubUsername;

  const WorkspaceDetailScreen({
    super.key,
    required this.workspaceId,
    required this.userId,
    required this.gitHubUsername,
  });

  @override
  ConsumerState<WorkspaceDetailScreen> createState() =>
      _WorkspaceDetailScreenState();
}

class _WorkspaceDetailScreenState extends ConsumerState<WorkspaceDetailScreen> {
  bool _isDeleting = false;
  String? _loadedTasksForTeamsSignature;

  @override
  void initState() {
    super.initState();
    context.read<WatchTeamBloc>().add(
      WatchAllTeamsEvent(
        workspaceId: widget.workspaceId,
        memberId: widget.userId,
        memberUsername: widget.gitHubUsername,
      ),
    );
    context.read<WatchMilestonesBloc>().add(
          WatchAllMilestonesEvent(widget.workspaceId),
        );
  }

  void _openMilestones(WorkspaceEntity workspace) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MilestoneListScreen(workspace: workspace),
      ),
    );
  }

  void _ensureTeamTasksLoaded(List<TeamEntity> teams) {
    if (teams.isEmpty) return;
    final signature = teams.map((t) => t.id).join(',');
    if (_loadedTasksForTeamsSignature == signature) return;
    _loadedTasksForTeamsSignature = signature;

    // loadTasks updates Riverpod state — must not run during build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final team in teams) {
        final key = teamTasksKey(
          workspaceId: team.workspaceId,
          teamId: team.id.toString(),
        );
        ref.read(tasksProvider(key).notifier).loadTasks(
              owner: team.resolvedOwner,
              repo: team.resolvedRepo,
            );
      }
    });
  }

  void _showCreateTeamSheet(WorkspaceEntity workspace) {
    CustomBottomSheet.show(
      context: context,
      child: TeamManagementBottomSheet(
        title: 'Create Team',
        description: 'Organize members and manage permissions.',
        orgName: workspace.githubOrgLogin,
        workspaceId: workspace.id,
        repoFullName: workspace.repositoryName,
        isEditing: false,
        currentTeamCount: workspace.numberOfTeams,
      ),
    );
  }

  void _openTeamChat(TeamEntity team, WorkspaceEntity workspace) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TeamChatScreen(team: team, workspace: workspace),
      ),
    );
  }

  void _onAnnouncementsTap() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Announcements coming soon'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  String _teamAcronym(String name) {
    if (name.trim().isEmpty) return 'T';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<WorkspaceActionBloc, WorkspaceActionState>(
          listener: (context, actionState) {
            if (actionState is WorkspaceDeletingState) {
              _isDeleting = true;
            } else if (actionState is WorkspaceDeletedState) {
              if (_isDeleting) {
                _isDeleting = false;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Workspace deleted successfully'),
                    backgroundColor: AppColors.success,
                  ),
                );
                Navigator.of(context).pop();
              }
            } else if (actionState is WorkspaceActionFailure) {
              if (_isDeleting) {
                _isDeleting = false;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(actionState.error),
                    backgroundColor: AppColors.error,
                  ),
                );
              }
            }
          },
        ),
        BlocListener<TeamsBloc, TeamsState>(
          listener: (context, teamsState) {
            if (teamsState is TeamCreatedState) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '${teamsState.team.name} Team created successfully',
                  ),
                  backgroundColor: AppColors.success,
                ),
              );
            } else if (teamsState is TeamUpdatedState) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Team updated successfully'),
                  backgroundColor: AppColors.success,
                ),
              );
            } else if (teamsState is TeamDeletedState) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Team deleted successfully'),
                  backgroundColor: AppColors.success,
                ),
              );
            } else if (teamsState is TeamFailure) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(teamsState.message),
                  backgroundColor: AppColors.error,
                ),
              );
            }
          },
        ),
      ],
      child: BlocBuilder<WorkspaceBloc, WorkspaceState>(
        builder: (context, state) {
          if (state is WorkspaceLoadingState) {
            return const Scaffold(
              backgroundColor: AppColors.background,
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (state is WorkspaceFailure) {
            return Scaffold(
              backgroundColor: AppColors.background,
              appBar: AppBar(
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              body: Center(
                child: Text('Error loading workspace: ${state.error}'),
              ),
            );
          }

          if (state is WorkspaceDisplayState) {
            final workspaceIndex = state.workspaces.indexWhere(
              (w) => w.id == widget.workspaceId,
            );

            if (workspaceIndex == -1) {
              return Scaffold(
                backgroundColor: AppColors.background,
                appBar: AppBar(
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                body: const Center(child: Text('Workspace not found')),
              );
            }

            final workspace = state.workspaces[workspaceIndex];
            final canCreateTeam = AccessControl.isWorkspaceAdmin(
              workspace: workspace,
              githubId: widget.userId,
            );

            return Scaffold(
              backgroundColor: AppColors.background,
              appBar: WorkspaceDetailAppBar(
                workspace: workspace,
                canManageWorkspace: canCreateTeam,
              ),
              floatingActionButton: canCreateTeam
                  ? FloatingActionButton(
                      onPressed: () => _showCreateTeamSheet(workspace),
                      backgroundColor: AppColors.primaryContainer,
                      shape: const CircleBorder(),
                      child: const Icon(
                        Icons.group_add,
                        color: AppColors.white,
                      ),
                    )
                  : null,
              body: BlocBuilder<WatchMilestonesBloc, WatchMilestonesState>(
                builder: (context, milestonesState) {
                  final activeMilestone =
                      milestonesState is WatchMilestonesLoaded &&
                              milestonesState.workspaceId == widget.workspaceId
                          ? milestonesState.activeMilestone
                          : null;
                  final remainingOpen = activeMilestone?.openIssueCount ?? 0;

                  return BlocBuilder<WatchTeamBloc, WatchTeamState>(
                    builder: (context, watchTeamState) {
                      List<TeamEntity> teams = [];
                      if (watchTeamState is TeamLoaded) {
                        teams = watchTeamState.teams;
                        _ensureTeamTasksLoaded(teams);
                      }

                      return CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: WorkspaceProgressHeader(
                          progress: activeMilestone?.progress ?? 0,
                          milestoneName:
                              activeMilestone?.title ?? 'No active milestone',
                          remainingTasks: remainingOpen,
                          hasMilestone: activeMilestone != null,
                          isOverdue: activeMilestone?.isOverdue ?? false,
                          onViewAll: () => _openMilestones(workspace),
                        ),
                      ),
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                          child: Text(
                            'Groups',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.mutedTextColor,
                            ),
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: WorkspaceGroupListTile(
                          title: 'Announcements',
                          subtitle: 'Workspace-wide updates · coming soon',
                          showPin: true,
                          leading: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFE4EC),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.campaign_rounded,
                              color: Color(0xFFE91E63),
                            ),
                          ),
                          onTap: _onAnnouncementsTap,
                        ),
                      ),
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                          child: Text(
                            'Groups you\'re in',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.mutedTextColor,
                            ),
                          ),
                        ),
                      ),
                      if (watchTeamState is TeamsLoadingState)
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (teams.isEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.xl),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.groups_outlined,
                                  size: 48,
                                  color: AppColors.secondary.withValues(
                                    alpha: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'No teams yet',
                                  style: AppTextStyles.title.copyWith(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Tap + to create a team and start chatting',
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.mutedTextColor,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final team = teams[index];
                              final color = Color(
                                (team.name.hashCode & 0x00FFFFFF) | 0xFF000000,
                              ).withValues(alpha: 0.85);
                              return WorkspaceGroupListTile(
                                title: team.name,
                                subtitle: 'No messages yet',
                                timeLabel:
                                    '${team.memberCount} ${team.memberCount == 1 ? 'member' : 'members'}',
                                leading: CircleAvatar(
                                  radius: 24,
                                  backgroundColor: color,
                                  backgroundImage: team.avatarUrl.isNotEmpty
                                      ? NetworkImage(team.avatarUrl)
                                      : null,
                                  child: team.avatarUrl.isEmpty
                                      ? Text(
                                          _teamAcronym(team.name),
                                          style: AppTextStyles.caption.copyWith(
                                            color: AppColors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        )
                                      : null,
                                ),
                                onTap: () => _openTeamChat(team, workspace),
                              );
                            },
                            childCount: teams.length,
                          ),
                        ),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: 88),
                      ),
                    ],
                  );
                    },
                  );
                },
              ),
            );
          }

          return const Scaffold(
            backgroundColor: AppColors.background,
            body: Center(child: CircularProgressIndicator()),
          );
        },
      ),
    );
  }
}

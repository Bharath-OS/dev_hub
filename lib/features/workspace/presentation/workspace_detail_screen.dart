import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/constants/repo_roles.dart';
import 'package:dev_hub/features/membership/bloc/watch_members_bloc/watch_members_bloc.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/task_management/providers/tasks_provider.dart';
import 'package:dev_hub/features/teams_management/bloc/teams_bloc.dart';
import 'package:dev_hub/features/teams_management/bloc/watch_teams_bloc/watch_team_bloc.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_action_bloc/workspace_action_bloc.dart'
    hide WorkspaceDisplayState;
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_detail_app_bar.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_members_section.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_milestone_card.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_overall_progress_card.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_quick_actions_grid.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_stats_row.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_tabs.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_teams_section.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_teams_tab.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class WorkspaceDetailScreen extends ConsumerStatefulWidget {
  final String workspaceId;

  const WorkspaceDetailScreen({super.key, required this.workspaceId});

  @override
  ConsumerState<WorkspaceDetailScreen> createState() =>
      _WorkspaceDetailScreenState();
}

class _WorkspaceDetailScreenState extends ConsumerState<WorkspaceDetailScreen> {
  int _selectedTabIndex = 0;
  bool _isDeleting = false;
  String? _loadedTasksForTeamsSignature;

  @override
  void initState() {
    super.initState();
    context.read<WatchTeamBloc>().add(WatchAllTeamsEvent(widget.workspaceId));
    context.read<WatchMembersBloc>().add(
      WatchAllMembersEvent(widget.workspaceId),
    );
  }

  void _ensureTeamTasksLoaded(List<TeamEntity> teams) {
    if (teams.isEmpty) return;
    final signature = teams.map((t) => t.id).join(',');
    if (_loadedTasksForTeamsSignature == signature) return;
    _loadedTasksForTeamsSignature = signature;

    for (final team in teams) {
      final key = teamTasksKey(
        workspaceId: team.workspaceId,
        teamId: team.id.toString(),
      );
      final owner = team.orgName;
      final repo = team.githubRepoName.isNotEmpty
          ? team.githubRepoName
          : team.githubRepoFullName.split('/').last;
      ref.read(tasksProvider(key).notifier).loadTasks(
            owner: owner,
            repo: repo,
          );
    }
  }

  void _onTabSelected(int index) {
    setState(() {
      _selectedTabIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        // Workspace Action Listener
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

        // Teams Management Action Listener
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

            return Scaffold(
              backgroundColor: AppColors.background,
              appBar: WorkspaceDetailAppBar(workspace: workspace),
              body: Column(
                children: [
                  WorkspaceTabs(
                    selectedIndex: _selectedTabIndex,
                    onTabSelected: _onTabSelected,
                  ),
                  Expanded(
                    child: BlocBuilder<WatchTeamBloc, WatchTeamState>(
                      builder: (context, watchTeamState) {
                        List<TeamEntity> teams = [];
                        if (watchTeamState is TeamLoaded) {
                          teams = watchTeamState.teams;
                          _ensureTeamTasksLoaded(teams);
                        }
                        return _buildTabContent(
                          workspace,
                          teams,
                          watchTeamState,
                        );
                      },
                    ),
                  ),
                ],
              ),
              bottomNavigationBar: CustomNavBar(
                currentIndex: 0,
                onTap: (index) {
                  if (index != 0) {
                    Navigator.of(context).pop();
                  }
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

  Widget _buildTabContent(
    WorkspaceEntity workspace,
    List<TeamEntity> teams,
    WatchTeamState watchTeamState,
  ) {
    switch (_selectedTabIndex) {
      case 0:
        return _buildOverviewTab(workspace, teams, watchTeamState);
      case 1:
        return WorkspaceTeamsTab(teams: teams, watchTeamState: watchTeamState);
      case 2:
        return _buildPlaceholderTab('Tasks Tab');
      case 3:
        return _buildPlaceholderTab('Activity Tab');
      default:
        return _buildOverviewTab(workspace, teams, watchTeamState);
    }
  }

  Widget _buildOverviewTab(
    WorkspaceEntity workspace,
    List<TeamEntity> teams,
    WatchTeamState watchTeamState,
  ) {
    final watchMembersState = context.watch<WatchMembersBloc>().state;
    List<MemberEntity> members = [];
    if (watchMembersState is MembersLoaded) {
      members = watchMembersState.members;
    }
    final taskCount =
        ref.watch(workspaceTaskCountProvider(widget.workspaceId));

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const WorkspaceOverallProgressCard(progress: 0.65),
          const SizedBox(height: AppSpacing.lg),
          WorkspaceStatsRow(
            teamCount: teams.isNotEmpty
                ? teams.length
                : workspace.numberOfTeams,
            developerCount: _countDevelopers(workspace, members),
            taskCount: taskCount,
            openPRCount: 0,
          ),
          const SizedBox(height: AppSpacing.lg),
          const WorkspaceMilestoneCard(),
          const SizedBox(height: AppSpacing.lg),
          WorkspaceTeamsSection(teams: teams),
          const SizedBox(height: AppSpacing.lg),
          WorkspaceMembersSection(workspace: workspace, members: members),
          const SizedBox(height: AppSpacing.lg),
          WorkspaceQuickActionsGrid(workspace: workspace),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  /// Number of workspace contributors: every member who is not a workspace
  /// admin. Counting "everyone but the admin" keeps the total correct whichever
  /// role value a document happens to hold, because the collection stores a mix
  /// of display labels ("Developer", "Team Lead", "Workspace Admin") and raw
  /// GitHub permissions ("pull", "maintain", "triage", "admin").
  int _countDevelopers(WorkspaceEntity workspace, List<MemberEntity> members) {
    return members
        .where((member) => !_isWorkspaceAdmin(member, workspace))
        .length;
  }

  /// A member is a workspace admin when the stored role says so, in either its
  /// label or raw GitHub-permission form, or when the document id is one of the
  /// workspace's admin ids.
  bool _isWorkspaceAdmin(MemberEntity member, WorkspaceEntity workspace) {
    final role = member.role.trim().toLowerCase();
    final isAdminRole =
        role == RepoRoles.workspaceAdmin.apiValue ||
        role == RepoRoles.workspaceAdmin.label.toLowerCase();
    if (isAdminRole) return true;
    return member.uid == workspace.adminId ||
        workspace.adminUids.contains(member.uid);
  }

  Widget _buildPlaceholderTab(String tabName) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.tab,
            size: 48,
            color: AppColors.secondary.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 12),
          Text(
            tabName,
            style: AppTextStyles.title.copyWith(
              color: AppColors.headingTextColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Content for $tabName will appear here',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.mutedTextColor,
            ),
          ),
        ],
      ),
    );
  }
}

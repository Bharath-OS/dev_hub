import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/core/utils/show_alert_dialog.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/features/milestone/bloc/watch_milestones_bloc/watch_milestones_bloc.dart';
import 'package:dev_hub/features/task_management/providers/tasks_provider.dart';
import 'package:dev_hub/features/teams_management/bloc/teams_bloc.dart';
import 'package:dev_hub/features/teams_management/bloc/watch_teams_bloc/watch_team_bloc.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/teams_management/presentation/widgets/team_management_bottom_sheet.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_action_bloc/workspace_action_bloc.dart'
    hide WorkspaceDisplayState;
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_detail_app_bar.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_group_list_tile.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_tabs.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_hub/workspace_hub_activity_tab.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_hub/workspace_hub_overview_tab.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_hub/workspace_hub_tasks_tab.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Workspace hub: active milestone, announcements, and teams.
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

class _WorkspaceDetailScreenState extends ConsumerState<WorkspaceDetailScreen>
    with SingleTickerProviderStateMixin {
  bool _isDeleting = false;
  bool _isLeaving = false;
  String? _loadedTasksForTeamsSignature;
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController =
        TabController(length: WorkspaceTabs.tabs.length, vsync: this)
          ..addListener(() {
            if (mounted) setState(() {});
          });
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

  Future<void> _refreshHub() async {
    context.read<WorkspaceBloc>().add(WatchWorkspacesEvent(widget.userId));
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
    _loadedTasksForTeamsSignature = null;
    await Future<void>.delayed(const Duration(milliseconds: 350));
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _openMilestones(WorkspaceEntity workspace) {
    context.openWorkspaceMilestones(workspace);
  }

  void _ensureTeamTasksLoaded(List<TeamEntity> teams) {
    if (teams.isEmpty) return;
    final signature = teams.map((t) => t.id).join(',');
    if (_loadedTasksForTeamsSignature == signature) return;
    _loadedTasksForTeamsSignature = signature;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final team in teams) {
        final key = teamTasksKey(
          workspaceId: team.workspaceId,
          teamId: team.id.toString(),
        );
        ref
            .read(tasksProvider(key).notifier)
            .loadTasks(owner: team.resolvedOwner, repo: team.resolvedRepo);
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

  Future<void> _showEditTeamSheet(
    TeamEntity team,
    WorkspaceEntity workspace,
    int teamCount,
  ) {
    return CustomBottomSheet.show(
      context: context,
      child: TeamManagementBottomSheet(
        title: 'Update Team',
        description: 'Edit the team details.',
        orgName: team.orgName.isNotEmpty
            ? team.orgName
            : workspace.githubOrgLogin,
        workspaceId: team.workspaceId,
        repoFullName: team.githubRepoFullName.isNotEmpty
            ? team.githubRepoFullName
            : workspace.repositoryName,
        isEditing: true,
        team: team,
        currentTeamCount: teamCount,
      ),
    );
  }

  Future<void> _confirmDeleteTeam(
    TeamEntity team,
    WorkspaceEntity workspace,
    int teamCount,
  ) async {
    final shouldDelete = await showAlertDialog(
      context: context,
      title: 'Delete Team',
      description: 'Do you really want to delete ${team.name}?',
    );
    if (shouldDelete != true || !mounted) return;
    context.read<TeamsBloc>().add(
      DeleteTeamEvent(
        orgName: team.orgName.isNotEmpty
            ? team.orgName
            : workspace.githubOrgLogin,
        teamSlug: team.githubTeamSlug,
        workspaceId: team.workspaceId,
        teamId: team.id,
        currentTeamCount: teamCount,
      ),
    );
  }

  void _openTeamChat(TeamEntity team, WorkspaceEntity workspace) {
    context.openTeamChat(team: team, workspace: workspace);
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
            } else if (actionState is WorkspaceActionLoading) {
              _isLeaving = true;
            } else if (actionState is WorkspaceDeletedState) {
              if (_isDeleting) {
                _isDeleting = false;
                showAppSuccess(context, 'Workspace deleted successfully');
                Navigator.of(context).pop();
              }
            } else if (actionState is LeftFromTheWorkspaceState) {
              _isLeaving = false;
              showAppSuccess(context, 'Left workspace');
              Navigator.of(context).pop();
            } else if (actionState is WorkspaceActionFailure) {
              if (_isDeleting) {
                _isDeleting = false;
                showAppError(
                  context,
                  actionState.error,
                  message: 'Could not delete workspace',
                );
              } else if (_isLeaving) {
                _isLeaving = false;
                showAppError(
                  context,
                  actionState.error,
                  message: 'Could not leave workspace',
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
            return Scaffold(
              backgroundColor: AppColors.pageOf(context),
              body: const Center(child: CircularProgressIndicator()),
            );
          }

          if (state is WorkspaceFailure) {
            return Scaffold(
              backgroundColor: AppColors.pageOf(context),
              appBar: AppBar(
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                title: const Text('Workspace'),
              ),
              body: _MessageState(
                icon: Icons.error_outline_rounded,
                iconColor: AppColors.error,
                iconBg: AppColors.errorContainer,
                title: 'Couldn’t load workspace',
                message: state.error,
              ),
            );
          }

          if (state is WorkspaceDisplayState) {
            final workspaceIndex = state.workspaces.indexWhere(
              (w) => w.id == widget.workspaceId,
            );

            if (workspaceIndex == -1) {
              return Scaffold(
                backgroundColor: AppColors.pageOf(context),
                appBar: AppBar(
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  title: const Text('Workspace'),
                ),
                body: const _MessageState(
                  icon: Icons.search_off_rounded,
                  iconColor: AppColors.primaryContainer,
                  iconBg: AppColors.pillBackground,
                  title: 'Workspace not found',
                  message:
                      'It may have been deleted or you no longer have access.',
                ),
              );
            }

            final workspace = state.workspaces[workspaceIndex];
            final canCreateTeam = AccessControl.isWorkspaceAdmin(
              workspace: workspace,
              githubId: widget.userId,
            );

            return Scaffold(
              backgroundColor: AppColors.pageOf(context),
              appBar: WorkspaceDetailAppBar(
                workspace: workspace,
                canManageWorkspace: canCreateTeam,
                canLeaveWorkspace: !canCreateTeam,
                leaveUserId: widget.userId,
                leaveUserRole: 'member',
                leaveGithubUsername: widget.gitHubUsername,
              ),
              floatingActionButton: canCreateTeam && _tabController.index == 1
                  ? FloatingActionButton.extended(
                      onPressed: () => _showCreateTeamSheet(workspace),
                      icon: const Icon(Icons.group_add_rounded),
                      label: const Text('Create team'),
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

                      return Column(
                        children: [
                          WorkspaceTabs(controller: _tabController),
                          Expanded(
                            child: RefreshIndicator(
                              color: AppColors.primary,
                              onRefresh: _refreshHub,
                              child: TabBarView(
                                controller: _tabController,
                                children: [
                                  WorkspaceHubOverviewTab(
                                    workspace: workspace,
                                    teams: teams,
                                    userId: widget.userId,
                                    githubUsername: widget.gitHubUsername,
                                    activeMilestone: activeMilestone,
                                    remainingOpen: remainingOpen,
                                    onViewMilestones: () =>
                                        _openMilestones(workspace),
                                    onCreateTeam: () =>
                                        _showCreateTeamSheet(workspace),
                                    onOpenTeams: () =>
                                        _tabController.animateTo(1),
                                  ),
                                  _WorkspaceTeamsTab(
                                    teams: teams,
                                    watchTeamState: watchTeamState,
                                    workspace: workspace,
                                    userId: widget.userId,
                                    gitHubUsername: widget.gitHubUsername,
                                    canCreateTeam: canCreateTeam,
                                    teamAcronym: _teamAcronym,
                                    onCreateTeam: () =>
                                        _showCreateTeamSheet(workspace),
                                    onEditTeam: (team) => _showEditTeamSheet(
                                      team,
                                      workspace,
                                      teams.length,
                                    ),
                                    onDeleteTeam: (team) => _confirmDeleteTeam(
                                      team,
                                      workspace,
                                      teams.length,
                                    ),
                                    onOpenChat: (team) =>
                                        _openTeamChat(team, workspace),
                                  ),
                                  WorkspaceHubTasksTab(
                                    workspace: workspace,
                                    teams: teams,
                                    githubUsername: widget.gitHubUsername,
                                  ),
                                  WorkspaceHubActivityTab(
                                    workspaceId: workspace.id,
                                    teams: teams,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            );
          }

          return Scaffold(
            backgroundColor: AppColors.pageOf(context),
            body: const Center(child: CircularProgressIndicator()),
          );
        },
      ),
    );
  }
}

class _WorkspaceTeamsTab extends StatelessWidget {
  final List<TeamEntity> teams;
  final WatchTeamState watchTeamState;
  final WorkspaceEntity workspace;
  final String userId;
  final String gitHubUsername;
  final bool canCreateTeam;
  final String Function(String name) teamAcronym;
  final VoidCallback onCreateTeam;
  final void Function(TeamEntity team) onEditTeam;
  final void Function(TeamEntity team) onDeleteTeam;
  final void Function(TeamEntity team) onOpenChat;

  const _WorkspaceTeamsTab({
    required this.teams,
    required this.watchTeamState,
    required this.workspace,
    required this.userId,
    required this.gitHubUsername,
    required this.canCreateTeam,
    required this.teamAcronym,
    required this.onCreateTeam,
    required this.onEditTeam,
    required this.onDeleteTeam,
    required this.onOpenChat,
  });

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: _SectionLabel(
            title: 'Teams',
            subtitle: teams.isEmpty
                ? 'Groups you collaborate in'
                : '${teams.length} ${teams.length == 1 ? 'team' : 'teams'}',
          ),
        ),
        if (watchTeamState is TeamsLoadingState)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: CircularProgressIndicator()),
          )
        else if (teams.isEmpty)
          SliverToBoxAdapter(
            child: _ListPanel(
              child: _TeamsEmptyState(
                canCreate: canCreateTeam,
                onCreate: onCreateTeam,
              ),
            ),
          )
        else
          SliverToBoxAdapter(
            child: _ListPanel(
              child: Column(
                children: [
                  for (var i = 0; i < teams.length; i++)
                    Builder(
                      builder: (context) {
                        final team = teams[i];
                        final color = Color(
                          (team.name.hashCode & 0x00FFFFFF) | 0xFF000000,
                        ).withValues(alpha: 0.85);
                        final canManageTeam = AccessControl.canManageTeam(
                          workspace: workspace,
                          team: team,
                          githubId: userId,
                          githubUsername: gitHubUsername,
                        );
                        return WorkspaceGroupListTile(
                          title: team.name,
                          subtitle: 'Open team chat',
                          timeLabel:
                              '${team.memberCount} ${team.memberCount == 1 ? 'member' : 'members'}',
                          showDivider: i < teams.length - 1,
                          leading: CircleAvatar(
                            radius: 24,
                            backgroundColor: color,
                            backgroundImage: team.avatarUrl.isNotEmpty
                                ? NetworkImage(team.avatarUrl)
                                : null,
                            child: team.avatarUrl.isEmpty
                                ? Text(
                                    teamAcronym(team.name),
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  )
                                : null,
                          ),
                          trailing: canManageTeam
                              ? PopupMenuButton<String>(
                                  icon: Icon(
                                    Icons.more_vert,
                                    size: 20,
                                    color: AppColors.mutedOf(context),
                                  ),
                                  padding: EdgeInsets.zero,
                                  color: Theme.of(context).colorScheme.surface,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: AppRadius.smBorderRadius,
                                    side: BorderSide(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.outlineVariant,
                                    ),
                                  ),
                                  onSelected: (option) {
                                    if (option == 'edit') {
                                      onEditTeam(team);
                                    } else if (option == 'delete') {
                                      onDeleteTeam(team);
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: ListTile(
                                        dense: true,
                                        contentPadding: EdgeInsets.zero,
                                        leading: Icon(
                                          Icons.edit_outlined,
                                          size: 20,
                                          color: AppColors.headingOf(context),
                                        ),
                                        title: Text(
                                          'Edit team',
                                          style: AppTextStyles.caption.copyWith(
                                            color: AppColors.headingOf(context),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: ListTile(
                                        dense: true,
                                        contentPadding: EdgeInsets.zero,
                                        leading: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 20,
                                          color: AppColors.error,
                                        ),
                                        title: Text(
                                          'Delete team',
                                          style: AppTextStyles.caption.copyWith(
                                            color: AppColors.error,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : null,
                          onTap: () => onOpenChat(team),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        SliverToBoxAdapter(child: SizedBox(height: canCreateTeam ? 88 : 32)),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionLabel({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTextStyles.title.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.headingOf(context),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: AppTextStyles.caption.copyWith(
              fontSize: 12,
              color: AppColors.mutedOf(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _ListPanel extends StatelessWidget {
  final Widget child;

  const _ListPanel({required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.cardOf(context),
          borderRadius: AppRadius.lgBorderRadius,
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadowSubtle,
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(borderRadius: AppRadius.lgBorderRadius, child: child),
      ),
    );
  }
}

class _TeamsEmptyState extends StatelessWidget {
  final bool canCreate;
  final VoidCallback onCreate;

  const _TeamsEmptyState({required this.canCreate, required this.onCreate});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xl,
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.pillBackground,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.groups_rounded,
              size: 30,
              color: AppColors.primaryContainer,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'No teams yet',
            style: AppTextStyles.title.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.headingOf(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            canCreate
                ? 'Create a team to start chatting and assigning work.'
                : 'Teams will appear here once a workspace admin creates them.',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption.copyWith(
              fontSize: 13,
              height: 1.4,
              color: AppColors.mutedOf(context),
            ),
          ),
          if (canCreate) ...[
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Create team'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primaryContainer,
                textStyle: AppTextStyles.button.copyWith(fontSize: 14),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String message;

  const _MessageState({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: iconColor, size: 30),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: AppTextStyles.title.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.headingOf(context),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: AppTextStyles.body.copyWith(
                fontSize: 13,
                color: AppColors.mutedOf(context),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

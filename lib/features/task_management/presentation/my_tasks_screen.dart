import 'package:dev_hub/core/layout/main_shell_scroll_padding.dart';
import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/core/utils/show_alert_dialog.dart';
import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/task_delete_copy.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:dev_hub/features/task_management/presentation/create_task_bottom_sheet.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_completion_celebration.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_kanban_board.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_list_tile.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_status_filter.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_status_filter_chips.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_view_toggle.dart';
import 'package:dev_hub/features/task_management/providers/my_tasks_provider.dart';
import 'package:dev_hub/features/task_management/providers/tasks_provider.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/teams_management/params/team_params.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/domain/current_organization_workspaces.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/providers/workspace_card_stats_provider.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:dev_hub/shared/presentation/widgets/snack_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MyTasksScreen extends ConsumerStatefulWidget {
  const MyTasksScreen({super.key});

  @override
  ConsumerState<MyTasksScreen> createState() => _MyTasksScreenState();
}

class _MyTasksScreenState extends ConsumerState<MyTasksScreen> {
  TaskListFilter _filter = TaskListFilter.all;
  bool _boardView = false;
  String? _workspaceFilterId;
  final Map<String, TeamEntity> _teamCache = {};

  /// Workspaces whose team list loaded, so a missing team means deleted.
  final Set<String> _loadedWorkspaceIds = {};
  Future<void>? _teamsLoad;
  bool _teamsReloadQueued = false;

  List<WorkspaceEntity> _currentOrgWorkspaces(WorkspaceDisplayState state) {
    final auth = context.read<AuthBloc>().state;
    final user = auth is AuthenticatedState ? auth.user : null;
    return workspacesForCurrentOrganization(
      workspaces: state.workspaces,
      currentOrganizationId: user?.currentOrganizationId,
      currentOrganizationLogin: user?.currentOrganizationLogin,
    );
  }

  String? get _githubUsername {
    final auth = context.read<AuthBloc>().state;
    if (auth is AuthenticatedState) return auth.user.githubUsername;
    return null;
  }

  String? get _githubId {
    final auth = context.read<AuthBloc>().state;
    if (auth is AuthenticatedState) return auth.user.githubId.toString();
    return null;
  }

  String? get _actorUid {
    final auth = context.read<AuthBloc>().state;
    if (auth is AuthenticatedState) return auth.user.id;
    return null;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _reload();
      _warmTeamCache();
    });
  }

  Future<void> _reload() async {
    if (!mounted) return;
    final username = _githubUsername;
    if (username == null || username.isEmpty) return;
    await ref.read(myTasksProvider.notifier).load(githubUsername: username);
  }

  Future<void> _warmTeamCache() {
    final pending = _teamsLoad;
    if (pending != null) return pending;
    final load = _loadTeams();
    _teamsLoad = load;
    return load.whenComplete(() {
      _teamsLoad = null;
      if (_teamsReloadQueued && mounted) {
        _teamsReloadQueued = false;
        _warmTeamCache();
      }
    });
  }

  Future<void> _loadTeams() async {
    final state = context.read<WorkspaceBloc>().state;
    if (state is! WorkspaceDisplayState) return;
    final getTeams = ref.read(getTeamsUseCaseProvider);

    Future<List<TeamEntity>?> load(String workspaceId) async {
      try {
        // Any workspace member can be assigned to any team's task, so load
        // every team here. An empty member id skips the membership filter.
        final result = await getTeams(
          TeamParams(workspaceId: workspaceId, memberId: ''),
        );
        return await result.fold<Future<List<TeamEntity>?>>(
          (_) async => null,
          (stream) => stream.first.timeout(const Duration(seconds: 8)),
        );
      } catch (_) {
        return null;
      }
    }

    final ids = _currentOrgWorkspaces(state).map((w) => w.id).toList();
    final results = await Future.wait(ids.map(load));
    if (!mounted) return;
    setState(() {
      for (var i = 0; i < ids.length; i++) {
        final teams = results[i];
        if (teams == null) continue;
        _teamCache.removeWhere((key, _) => key.startsWith('${ids[i]}|'));
        for (final team in teams) {
          _teamCache['${ids[i]}|${team.id}'] = team;
        }
        _loadedWorkspaceIds.add(ids[i]);
      }
    });
  }

  bool _isAssigned(TasksEntity task) => AccessControl.canUpdateTask(
    task: task,
    githubUsername: _githubUsername ?? '',
  );

  /// The signed-in user's tasks, without tasks from deleted
  /// workspaces/teams (orphans after cascade gaps).
  List<TasksEntity> _liveTasks(List<TasksEntity> tasks) {
    final wsState = context.read<WorkspaceBloc>().state;
    final liveWorkspaceIds = wsState is WorkspaceDisplayState
        ? _currentOrgWorkspaces(wsState).map((w) => w.id).toSet()
        : <String>{};

    return tasks.where((task) {
      if (!_isAssigned(task)) return false;
      if (!liveWorkspaceIds.contains(task.workspaceId)) return false;
      if (!_loadedWorkspaceIds.contains(task.workspaceId)) return true;
      return _teamFor(task) != null;
    }).toList();
  }

  /// Resolves the task's team, or tells the user why [action] can't proceed.
  Future<TeamEntity?> _requireTeam(TasksEntity task, String action) async {
    var team = _teamFor(task);
    if (team != null) return team;
    await _warmTeamCache();
    if (!mounted) return null;
    team = _teamFor(task);
    if (team != null) return team;
    final deleted =
        _workspaceFor(task.workspaceId) == null ||
        _loadedWorkspaceIds.contains(task.workspaceId);
    showAppError(
      context,
      null,
      message: deleted
          ? "This task's workspace or team was deleted and can no longer be $action."
          : "Couldn't load this task's team. Please try again.",
    );
    return null;
  }

  TeamEntity? _teamFor(TasksEntity task) {
    return _teamCache['${task.workspaceId}|${task.teamId}'];
  }

  WorkspaceEntity? _workspaceFor(String workspaceId) {
    final state = context.read<WorkspaceBloc>().state;
    if (state is! WorkspaceDisplayState) return null;
    for (final ws in _currentOrgWorkspaces(state)) {
      if (ws.id == workspaceId) return ws;
    }
    return null;
  }

  String _workspaceName(String workspaceId) {
    return _workspaceFor(workspaceId)?.name ?? 'Workspace';
  }

  Future<void> _openDetail(TasksEntity task) async {
    final username = _githubUsername;
    if (username == null) return;

    final team = await _requireTeam(task, 'opened');
    if (team == null || !mounted) return;
    await context.openTaskDetail(
      team: team,
      task: task,
      githubUsername: username,
    );
    await _reload();
  }

  Future<void> _openEdit(TasksEntity task) async {
    if (!_isAssigned(task)) return;
    final team = await _requireTeam(task, 'edited');
    if (team == null || !mounted) return;
    CustomBottomSheet.show(
      context: context,
      child: CreateTaskBottomSheet(team: team, task: task),
    ).then((_) => _reload());
  }

  Future<void> _transitionTask(TasksEntity task, TaskStatus target) async {
    if (!_isAssigned(task)) return;
    final username = _githubUsername;
    if (username == null) return;
    final team = await _requireTeam(task, 'updated');
    if (team == null || !mounted) return;
    final key = teamTasksKey(
      workspaceId: team.workspaceId,
      teamId: team.id.toString(),
    );
    if (TaskStatusWorkflow.isFinished(target) &&
        TaskStatusWorkflow.completionBlockedByOpenPullRequest(task)) {
      CustomSnackBar.showInfo(
        context: context,
        message: TaskStatusWorkflow.openPullRequestCompletionNote,
      );
      return;
    }
    final label = TaskStatusWorkflow.actionLabel(task.status, target);
    // Ensure team provider has this task in state for mutations.
    await ref
        .read(tasksProvider(key).notifier)
        .loadTasks(owner: team.resolvedOwner, repo: team.resolvedRepo);
    final success = await ref
        .read(tasksProvider(key).notifier)
        .transitionTaskStatus(
          TransitionTaskStatusParams(
            task: task,
            targetStatus: target,
            owner: team.resolvedOwner,
            repo: team.resolvedRepo,
            workspaceId: team.workspaceId,
            teamId: team.id.toString(),
            actorLogin: username,
            actorUid: _actorUid,
          ),
        );
    if (!mounted) return;
    if (success) {
      CustomSnackBar.showSuccess(context: context, message: label);
      if (TaskStatusWorkflow.isFinished(target)) {
        TaskCompletionCelebration.show(context);
      }
      await _reload();
    } else {
      showAppError(
        context,
        ref.read(tasksProvider(key)).error,
        fallback: 'Could not update the task. Please try again.',
      );
    }
  }

  Future<void> _delete(TasksEntity task) async {
    final username = _githubUsername;
    if (username == null) return;
    final team = await _requireTeam(task, 'deleted');
    if (team == null || !mounted) return;
    final confirmed = await showAlertDialog(
      context: context,
      title: 'Delete Task',
      description: taskDeleteDialogDescription(task),
    );
    if (confirmed != true || !mounted) return;
    final key = teamTasksKey(
      workspaceId: team.workspaceId,
      teamId: team.id.toString(),
    );
    await ref
        .read(tasksProvider(key).notifier)
        .loadTasks(owner: team.resolvedOwner, repo: team.resolvedRepo);
    final success = await ref
        .read(tasksProvider(key).notifier)
        .deleteTask(
          DeleteIssueParams(
            issueId: task.id,
            workspaceId: team.workspaceId,
            teamId: team.id.toString(),
            owner: team.resolvedOwner,
            repo: team.resolvedRepo,
            actorLogin: username,
            actorUid: _actorUid,
          ),
        );
    if (!mounted) return;
    if (success) {
      CustomSnackBar.showSuccess(context: context, message: 'Task deleted');
      await _reload();
    } else {
      showAppError(
        context,
        ref.read(tasksProvider(key)).error,
        fallback: 'Could not delete the task. Please try again.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(myTasksProvider);
    context.watch<AuthBloc>();
    final workspaceState = context.watch<WorkspaceBloc>().state;
    final workspaces = workspaceState is WorkspaceDisplayState
        ? _currentOrgWorkspaces(workspaceState)
        : const <WorkspaceEntity>[];

    final liveTasks = _liveTasks(state.tasks);
    final workspaceScoped = _workspaceFilterId == null
        ? liveTasks
        : liveTasks.where((t) => t.workspaceId == _workspaceFilterId).toList();
    // Status filters apply to the list view only.
    final listFiltered = applyTaskFilters(
      tasks: workspaceScoped,
      statusFilter: _filter,
    );

    return BlocListener<WorkspaceBloc, WorkspaceState>(
      listenWhen: (prev, next) {
        if (next is! WorkspaceDisplayState) return false;
        if (prev is! WorkspaceDisplayState) return true;
        final prevIds = _currentOrgWorkspaces(prev).map((w) => w.id).join(',');
        final nextIds = _currentOrgWorkspaces(next).map((w) => w.id).join(',');
        return prevIds != nextIds;
      },
      listener: (context, state) {
        if (_teamsLoad != null) {
          _teamsReloadQueued = true;
        } else {
          _warmTeamCache();
        }
      },
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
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
                    'My Tasks',
                    style: AppTextStyles.title.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.headingOf(context),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Tasks assigned to you across all workspaces',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.mutedOf(context),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TaskViewToggle(
                    board: _boardView,
                    onChanged: (board) => setState(() => _boardView = board),
                  ),
                  if (!_boardView) ...[
                    const SizedBox(height: AppSpacing.sm),
                    TaskStatusFilterChips(
                      selected: _filter,
                      tasks: workspaceScoped,
                      onSelected: (f) => setState(() => _filter = f),
                    ),
                  ],
                  if (workspaces.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      height: 38,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: workspaces.length + 1,
                        separatorBuilder: (_, _) =>
                            const SizedBox(width: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          if (index == 0) {
                            final selected = _workspaceFilterId == null;
                            return _WorkspaceChip(
                              label: 'All workspaces',
                              selected: selected,
                              onTap: () =>
                                  setState(() => _workspaceFilterId = null),
                            );
                          }
                          final ws = workspaces[index - 1];
                          return _WorkspaceChip(
                            label: ws.name,
                            selected: _workspaceFilterId == ws.id,
                            onTap: () =>
                                setState(() => _workspaceFilterId = ws.id),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.accentOf(context),
                onRefresh: () async {
                  await _warmTeamCache();
                  await _reload();
                },
                child: _buildBody(state, workspaceScoped, listFiltered),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    MyTasksState state,
    List<TasksEntity> workspaceScoped,
    List<TasksEntity> listFiltered,
  ) {
    if (state.isLoading && state.tasks.isEmpty) {
      return Center(
        child: CircularProgressIndicator(color: AppColors.accentOf(context)),
      );
    }
    if (state.error != null && state.tasks.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.2),
          Icon(
            Icons.error_outline,
            size: 48,
            color: AppColors.errorOf(context),
          ),
          SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Text(
              failureMessage(
                state.error,
                fallback: 'Could not load your tasks. Please try again.',
              ),
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(
                color: AppColors.errorOf(context),
              ),
            ),
          ),
          Center(
            child: TextButton(onPressed: _reload, child: const Text('Retry')),
          ),
        ],
      );
    }

    final username = _githubUsername ?? '';
    final githubId = _githubId ?? '';

    if (_boardView) {
      if (workspaceScoped.isEmpty) {
        return ListView(
          physics: AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(height: MediaQuery.of(context).size.height * 0.2),
            Icon(
              Icons.assignment_turned_in_outlined,
              size: 48,
              color: AppColors.mutedOf(context),
            ),
            SizedBox(height: AppSpacing.md),
            Text(
              'No tasks here',
              textAlign: TextAlign.center,
              style: AppTextStyles.title.copyWith(fontSize: 18),
            ),
            SizedBox(height: 4),
            Text(
              'Assigned tasks will show up here.',
              textAlign: TextAlign.center,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.mutedOf(context),
              ),
            ),
          ],
        );
      }
      return LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: constraints.maxHeight,
              child: TaskKanbanBoard(
                tasks: workspaceScoped,
                canMove: _isAssigned,
                onOpen: _openDetail,
                onMove: _transitionTask,
                onRejected: (message) {
                  CustomSnackBar.show(
                    context: context,
                    message: message,
                    color: AppColors.errorOf(context),
                  );
                },
              ),
            ),
          );
        },
      );
    }

    if (listFiltered.isEmpty) {
      return ListView(
        physics: AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.2),
          Icon(
            Icons.assignment_turned_in_outlined,
            size: 48,
            color: AppColors.mutedOf(context),
          ),
          SizedBox(height: AppSpacing.md),
          Text(
            'No tasks here',
            textAlign: TextAlign.center,
            style: AppTextStyles.title.copyWith(fontSize: 18),
          ),
          SizedBox(height: 4),
          Text(
            'Assigned tasks matching this filter will show up here.',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.mutedOf(context),
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.lg + mainShellScrollBottomPadding(context),
      ),
      itemCount: listFiltered.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        final task = listFiltered[index];
        final team = _teamFor(task);
        final canEdit = _isAssigned(task);
        final canDelete =
            team != null &&
            AccessControl.canDeleteTask(
              team: team,
              githubId: githubId,
              githubUsername: username,
              workspace: _workspaceFor(task.workspaceId),
            );
        return TaskListTile(
          task: task,
          workspaceLabel: _workspaceName(task.workspaceId),
          teamLabel: team?.name,
          canEditOrComplete: canEdit,
          canDelete: canDelete,
          onTap: () => _openDetail(task),
          onEdit: canEdit ? () => _openEdit(task) : null,
          onTransition: canEdit
              ? (target) => _transitionTask(task, target)
              : null,
          onDelete: canDelete ? () => _delete(task) : null,
        );
      },
    );
  }
}

class _WorkspaceChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _WorkspaceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryFixedOf(context)
              : AppColors.cardOf(context),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: selected
                ? AppColors.accentOf(context)
                : AppColors.borderOf(context),
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.caption.copyWith(
            fontWeight: FontWeight.w600,
            color: selected
                ? AppColors.accentOf(context)
                : AppColors.headingOf(context),
          ),
        ),
      ),
    );
  }
}

import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/layout/fab_scroll_padding.dart';
import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/core/utils/show_alert_dialog.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/membership/bloc/watch_members_bloc/watch_members_bloc.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/task_delete_copy.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:dev_hub/features/task_management/presentation/create_task_bottom_sheet.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_kanban_board.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_list_tile.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_status_filter.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_status_filter_chips.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_view_toggle.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/tasks_feature_entry_bar.dart';
import 'package:dev_hub/features/task_management/providers/tasks_provider.dart';
import 'package:dev_hub/features/github_app/presentation/widgets/github_app_feature_entries.dart';
import 'package:dev_hub/features/github_app/presentation/widgets/github_repo_connection_banner.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:dev_hub/shared/presentation/widgets/snack_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TeamTasksScreen extends ConsumerStatefulWidget {
  final TeamEntity team;
  final String githubUsername;
  final bool initialBoardView;

  const TeamTasksScreen({
    super.key,
    required this.team,
    required this.githubUsername,
    this.initialBoardView = false,
  });

  @override
  ConsumerState<TeamTasksScreen> createState() => _TeamTasksScreenState();
}

class _TeamTasksScreenState extends ConsumerState<TeamTasksScreen> {
  TaskListFilter _filter = TaskListFilter.all;
  late bool _boardView = widget.initialBoardView;

  String get _tasksKey => teamTasksKey(
    workspaceId: widget.team.workspaceId,
    teamId: widget.team.id.toString(),
  );

  String get _owner => widget.team.resolvedOwner;
  String get _repo => widget.team.resolvedRepo;

  WorkspaceEntity? _workspace() {
    final state = context.read<WorkspaceBloc>().state;
    if (state is! WorkspaceDisplayState) return null;
    for (final ws in state.workspaces) {
      if (ws.id == widget.team.workspaceId) return ws;
    }
    return null;
  }

  List<MemberEntity> _members() {
    final state = context.read<WatchMembersBloc>().state;
    if (state is MembersLoaded) return state.members;
    return const [];
  }

  ({String githubId, String? actorUid}) _actor() {
    final auth = context.read<AuthBloc>().state;
    if (auth is! AuthenticatedState) {
      return (githubId: '', actorUid: null);
    }
    return (githubId: auth.user.githubId.toString(), actorUid: auth.user.id);
  }

  bool get _canCreateTask {
    final actor = _actor();
    return AccessControl.canManageTeam(
      workspace: _workspace(),
      team: widget.team,
      githubId: actor.githubId,
      githubUsername: widget.githubUsername,
      members: _members(),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(tasksProvider(_tasksKey).notifier)
          .loadTasks(owner: _owner, repo: _repo);
    });
  }

  void _openCreateTaskSheet() {
    CustomBottomSheet.show(
      context: context,
      child: CreateTaskBottomSheet(team: widget.team),
    );
  }

  void _openMilestones() {
    final workspace = _workspace();
    if (workspace == null) {
      CustomSnackBar.show(
        context: context,
        message:
            'Workspace unavailable. Open milestones from the workspace hub.',
        color: AppColors.errorOf(context),
      );
      return;
    }
    context.openWorkspaceMilestones(workspace);
  }

  void _openEditTaskSheet(TasksEntity task) {
    CustomBottomSheet.show(
      context: context,
      child: CreateTaskBottomSheet(team: widget.team, task: task),
    );
  }

  void _openDetail(TasksEntity task) {
    context.openTaskDetail(
      team: widget.team,
      task: task,
      githubUsername: widget.githubUsername,
    );
  }

  Future<void> _transitionTask(TasksEntity task, TaskStatus target) async {
    final actor = _actor();
    final label = TaskStatusWorkflow.actionLabel(task.status, target);
    final success = await ref
        .read(tasksProvider(_tasksKey).notifier)
        .transitionTaskStatus(
          TransitionTaskStatusParams(
            task: task,
            targetStatus: target,
            owner: _owner,
            repo: _repo,
            workspaceId: widget.team.workspaceId,
            teamId: widget.team.id.toString(),
            actorLogin: widget.githubUsername,
            actorUid: actor.actorUid,
          ),
        );

    if (!mounted) return;

    if (success) {
      final doneMessage = TaskStatusWorkflow.isFinished(target)
          ? '$label — task finished'
          : label;
      CustomSnackBar.showSuccess(context: context, message: doneMessage);
    } else {
      final error = ref.read(tasksProvider(_tasksKey)).error;
      showAppError(
        context,
        error,
        fallback: 'Could not update task status. Please try again.',
      );
    }
  }

  Future<void> _confirmDeleteTask(TasksEntity task) async {
    final confirmed = await showAlertDialog(
      context: context,
      title: 'Delete Task',
      description: taskDeleteDialogDescription(task),
    );
    if (confirmed != true || !mounted) return;

    final actor = _actor();
    final success = await ref
        .read(tasksProvider(_tasksKey).notifier)
        .deleteTask(
          DeleteIssueParams(
            issueId: task.id,
            workspaceId: widget.team.workspaceId,
            teamId: widget.team.id.toString(),
            owner: _owner,
            repo: _repo,
            actorLogin: widget.githubUsername,
            actorUid: actor.actorUid,
          ),
        );

    if (!mounted) return;

    if (success) {
      CustomSnackBar.showSuccess(
        context: context,
        message: task.hasGitHubIssue
            ? 'Issue closed as not planned and removed from DevHub'
            : 'Task removed from DevHub',
      );
    } else {
      final error = ref.read(tasksProvider(_tasksKey)).error;
      showAppError(
        context,
        error,
        fallback: 'Could not delete task. Please try again.',
      );
    }
  }

  Future<void> _refresh() async {
    await ref
        .read(tasksProvider(_tasksKey).notifier)
        .loadTasks(owner: _owner, repo: _repo);
  }

  @override
  Widget build(BuildContext context) {
    final tasksState = ref.watch(tasksProvider(_tasksKey));
    final teamName = widget.team.name.isNotEmpty ? widget.team.name : 'Team';
    // List view filters; Kanban keeps every task and scroll-highlights instead.
    final listFiltered = applyTaskFilters(
      tasks: tasksState.tasks,
      statusFilter: _filter,
    );
    final openCount = tasksState.tasks
        .where(TaskOpenPredicate.matchesTask)
        .length;

    return Scaffold(
      backgroundColor: AppColors.pageOf(context),
      appBar: AppBar(
        backgroundColor: AppColors.cardOf(context),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.headingOf(context)),
          onPressed: () => context.popOrGo(
            AppRoutePaths.teamChat(
              workspaceId: widget.team.workspaceId,
              teamId: widget.team.id.toString(),
            ),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tasks',
              style: AppTextStyles.title.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.headingOf(context),
              ),
            ),
            Text(
              teamName,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.mutedOf(context),
              ),
            ),
          ],
        ),
        actions: [
          TasksFeatureEntryBar(onMilestonesTap: _openMilestones),
          if (tasksState.tasks.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.pillOf(context),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$openCount open',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.accentOf(context),
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(49),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.sm,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TaskViewToggle(
                    board: _boardView,
                    onChanged: (board) => setState(() => _boardView = board),
                  ),
                ),
              ),
              Container(height: 1, color: AppColors.borderOf(context)),
            ],
          ),
        ),
      ),
      floatingActionButton: _canCreateTask
          ? FloatingActionButton.extended(
              onPressed: tasksState.isSubmitting ? null : _openCreateTaskSheet,
              backgroundColor: AppColors.primaryFillOf(context),
              foregroundColor: AppColors.onPrimaryFillOf(context),
              elevation: 2,
              icon: const Icon(Icons.add_task_rounded),
              label: const Text('Create Task'),
            )
          : null,
      body: Stack(
        children: [
          Column(
            children: [
              GitHubRepoConnectionBanner(team: widget.team),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  0,
                ),
                child: Material(
                  color: AppColors.cardOf(context),
                  borderRadius: AppRadius.mdBorderRadius,
                  child: Column(
                    children: [
                      GitHubRepoLinkEntry(team: widget.team, dense: true),
                      Divider(height: 1, color: AppColors.borderOf(context)),
                      GitHubPullRequestsEntry(team: widget.team, dense: true),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.sm,
                ),
                child: TaskStatusFilterChips(
                  selected: _filter,
                  tasks: tasksState.tasks,
                  onSelected: (f) {
                    // Clear "No overdue tasks" (and any other chip snackbar)
                    // as soon as another chip is tapped.
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    setState(() => _filter = f);
                  },
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.accentOf(context),
                  onRefresh: _refresh,
                  child: _buildBody(tasksState, listFiltered),
                ),
              ),
            ],
          ),
          if (tasksState.isSubmitting)
            ColoredBox(
              color: AppColors.scrimOverlay,
              child: Center(
                child: CircularProgressIndicator(color: AppColors.accentOf(context)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBody(TasksState tasksState, List<TasksEntity> listFiltered) {
    if (tasksState.isLoading && tasksState.tasks.isEmpty) {
      return Center(
        child: CircularProgressIndicator(color: AppColors.accentOf(context)),
      );
    }

    if (tasksState.error != null && tasksState.tasks.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.25),
          Icon(Icons.error_outline, size: 48, color: AppColors.errorOf(context)),
          SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Text(
              failureMessage(
                tasksState.error,
                fallback: 'Could not load tasks. Please try again.',
              ),
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(color: AppColors.errorOf(context)),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: TextButton(onPressed: _refresh, child: const Text('Retry')),
          ),
        ],
      );
    }

    final actor = _actor();
    final workspace = _workspace();
    final members = _members();

    if (_boardView) {
      if (tasksState.tasks.isEmpty) {
        return _emptyTasksBody(
          title: 'No tasks yet',
          subtitle: 'Create a task to track work for this team.',
        );
      }
      return LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: constraints.maxHeight,
              child: TaskKanbanBoard(
                tasks: tasksState.tasks,
                focusFilter: _filter,
                canMove: (task) => AccessControl.canTransitionTaskStatus(
                  task: task,
                  team: widget.team,
                  githubId: actor.githubId,
                  githubUsername: widget.githubUsername,
                  workspace: workspace,
                  members: members,
                ),
                onOpen: _openDetail,
                onMove: _transitionTask,
                onRejected: (message) {
                  CustomSnackBar.show(
                    context: context,
                    message: message,
                    color: AppColors.errorOf(context),
                  );
                },
                onOverdueEmpty: () {
                  CustomSnackBar.showInfo(
                    context: context,
                    message: 'No overdue tasks',
                  );
                },
              ),
            ),
          );
        },
      );
    }

    if (listFiltered.isEmpty) {
      return _emptyTasksBody(
        title: tasksState.tasks.isEmpty ? 'No tasks yet' : 'No matching tasks',
        subtitle: tasksState.tasks.isEmpty
            ? 'Create a task to track work for this team.'
            : 'Try a different filter.',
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
        fabListBottomPadding(context, hasFab: _canCreateTask),
      ),
      itemCount: listFiltered.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        final task = listFiltered[index];
        final canEdit = AccessControl.canEditOrCompleteTask(
          task: task,
          team: widget.team,
          githubId: actor.githubId,
          githubUsername: widget.githubUsername,
          workspace: workspace,
          members: members,
        );
        final canTransition = AccessControl.canTransitionTaskStatus(
          task: task,
          team: widget.team,
          githubId: actor.githubId,
          githubUsername: widget.githubUsername,
          workspace: workspace,
          members: members,
        );
        final canDelete = AccessControl.canDeleteTask(
          team: widget.team,
          githubId: actor.githubId,
          githubUsername: widget.githubUsername,
          workspace: workspace,
          members: members,
        );
        return TaskListTile(
          task: task,
          canEditOrComplete: canEdit,
          canDelete: canDelete,
          onTap: () => _openDetail(task),
          onEdit: canEdit ? () => _openEditTaskSheet(task) : null,
          onTransition: canTransition
              ? (target) => _transitionTask(task, target)
              : null,
          onDelete: canDelete ? () => _confirmDeleteTask(task) : null,
        );
      },
    );
  }

  Widget _emptyTasksBody({required String title, required String subtitle}) {
    return ListView(
      physics: AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.2),
        Center(
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.pillOf(context),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.accentOf(context).withValues(alpha: 0.12),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Icon(
              Icons.assignment_outlined,
              size: 36,
              color: AppColors.accentOf(context),
            ),
          ),
        ),
        SizedBox(height: AppSpacing.md),
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppTextStyles.title.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.headingOf(context),
          ),
        ),
        SizedBox(height: AppSpacing.xs),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.mutedOf(context),
          ),
        ),
      ],
    );
  }
}

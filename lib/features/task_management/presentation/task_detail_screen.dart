import 'package:go_router/go_router.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/core/utils/safe_launch_url.dart';
import 'package:dev_hub/core/utils/show_alert_dialog.dart';
import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/task_management/domain/entity/task_activity_entity.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/task_delete_copy.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';
import 'package:dev_hub/features/task_management/presentation/create_task_bottom_sheet.dart';
import 'package:dev_hub/features/task_management/presentation/task_permissions.dart';
import 'package:dev_hub/features/task_management/presentation/task_detail_close_guard.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_completion_celebration.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_status_actions.dart';
import 'package:dev_hub/features/task_management/providers/live_task_provider.dart';
import 'package:dev_hub/features/task_management/providers/task_activity_provider.dart';
import 'package:dev_hub/features/task_management/providers/tasks_provider.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:dev_hub/shared/presentation/widgets/snack_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class TaskDetailScreen extends ConsumerStatefulWidget {
  final TeamEntity team;
  final TasksEntity task;
  final String githubUsername;

  const TaskDetailScreen({
    super.key,
    required this.team,
    required this.task,
    required this.githubUsername,
  });

  @override
  ConsumerState<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends ConsumerState<TaskDetailScreen> {
  String get _tasksKey => teamTasksKey(
    workspaceId: widget.team.workspaceId,
    teamId: widget.team.id.toString(),
  );

  String get _owner => widget.team.resolvedOwner;
  String get _repo => widget.team.resolvedRepo;

  LiveTaskKey get _liveTaskKey => LiveTaskKey(
    workspaceId: widget.team.workspaceId,
    teamId: widget.team.id.toString(),
    taskId: widget.task.id,
  );

  TasksEntity _resolveTask(AsyncValue<TasksEntity?> liveAsync) {
    return liveAsync.when(
      data: (live) => live ?? widget.task,
      loading: () => widget.task,
      error: (_, _) => widget.task,
    );
  }

  final _closeGuard = TaskDetailCloseGuard();

  void _closeAfterDelete() {
    final route = ModalRoute.of(context);
    final listLocation = AppRoutePaths.teamTasks(
      workspaceId: widget.team.workspaceId,
      teamId: widget.team.id.toString(),
    );
    _closeGuard.closeOnce(
      mounted: mounted,
      isCurrent: route == null || route.isCurrent,
      canPop: context.canPop(),
      pop: () => context.pop(true),
      goFallback: () => context.go(listLocation),
    );
  }

  /// When the live doc disappears after a successful delete (or remote delete),
  /// leave the details route so the user is not stuck on a ghost Reopen screen.
  void _popIfTaskDeleted(AsyncValue<TasksEntity?> liveAsync) {
    final deleted = liveAsync.maybeWhen(
      data: (live) => live == null,
      orElse: () => false,
    );
    if (!deleted || !mounted || _closeGuard.isClosing) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _closeAfterDelete();
    });
  }

  WorkspaceEntity? _workspace() =>
      TaskPermissions.workspace(context, widget.team.workspaceId);

  List<MemberEntity> _members() =>
      TaskPermissions.members(context, widget.team.workspaceId);

  ({String githubId, String? actorUid}) _actor() {
    final auth = context.read<AuthBloc>().state;
    if (auth is! AuthenticatedState) {
      return (githubId: '', actorUid: null);
    }
    return (githubId: auth.user.githubId.toString(), actorUid: auth.user.id);
  }

  bool _canTransitionStatus(TasksEntity task) {
    final actor = _actor();
    return AccessControl.canTransitionTaskStatus(
      task: task,
      team: widget.team,
      githubId: actor.githubId,
      githubUsername: widget.githubUsername,
      workspace: _workspace(),
      members: _members(),
    );
  }

  bool _canEditOrComplete(TasksEntity task) {
    final actor = _actor();
    return AccessControl.canEditOrCompleteTask(
      task: task,
      team: widget.team,
      githubId: actor.githubId,
      githubUsername: widget.githubUsername,
      workspace: _workspace(),
      members: _members(),
    );
  }

  bool get _canDelete {
    final actor = _actor();
    return AccessControl.canDeleteTask(
      team: widget.team,
      githubId: actor.githubId,
      githubUsername: widget.githubUsername,
      workspace: _workspace(),
      members: _members(),
    );
  }

  @override
  void initState() {
    super.initState();
    TaskPermissions.ensureMembers(context, widget.team.workspaceId);
  }

  void _openEdit(TasksEntity task) {
    if (!TaskPermissions.ensureCanEdit(
      context,
      team: widget.team,
      task: task,
      githubUsername: widget.githubUsername,
    )) {
      return;
    }
    CustomBottomSheet.show(
      context: context,
      child: CreateTaskBottomSheet(team: widget.team, task: task),
    );
  }

  Future<void> _transitionStatus(TasksEntity task, TaskStatus target) async {
    if (!TaskPermissions.ensureCanEdit(
      context,
      team: widget.team,
      task: task,
      githubUsername: widget.githubUsername,
    )) {
      return;
    }
    final actor = _actor();
    final auth = context.read<AuthBloc>().state;
    final displayName = auth is AuthenticatedState
        ? (auth.user.displayName.trim().isNotEmpty
              ? auth.user.displayName.trim()
              : widget.githubUsername)
        : widget.githubUsername;
    if (TaskStatusWorkflow.isFinished(target) &&
        TaskStatusWorkflow.completionBlockedByOpenPullRequest(task)) {
      CustomSnackBar.showInfo(
        context: context,
        message: TaskStatusWorkflow.openPullRequestCompletionNote,
      );
      return;
    }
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
            actorDisplayName: displayName,
          ),
        );
    if (!mounted) return;
    if (success) {
      CustomSnackBar.showSuccess(context: context, message: label);
      if (TaskStatusWorkflow.isFinished(target)) {
        TaskCompletionCelebration.show(context);
      }
    } else {
      showAppError(
        context,
        ref.read(tasksProvider(_tasksKey)).error,
        fallback: 'Could not update the task. Please try again.',
      );
    }
  }

  Future<void> _delete(TasksEntity task) async {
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
      // Phone layouts clear route-scoped snacks on pop — show on root/host
      // messenger after the detail route is gone.
      showAppSuccessSurvivingPop(context, 'Task deleted');
      // Leave details immediately; the close guard prevents a second pop when
      // the live stream later emits null for the deleted doc.
      _closeAfterDelete();
    } else {
      showAppError(
        context,
        ref.read(tasksProvider(_tasksKey)).error,
        fallback: 'Could not delete the task. Please try again.',
      );
    }
  }

  Future<void> _openUrl(String? url) async {
    await safeLaunchUrl(context, url);
  }

  @override
  Widget build(BuildContext context) {
    TaskPermissions.watch(context);
    final liveAsync = ref.watch(liveTaskProvider(_liveTaskKey));
    _popIfTaskDeleted(liveAsync);
    final task = _resolveTask(liveAsync);
    final activitiesAsync = ref.watch(
      taskActivitiesProvider(
        TaskActivityKey(
          workspaceId: widget.team.workspaceId,
          teamId: widget.team.id.toString(),
          issueId: task.id,
        ),
      ),
    );
    final submitting = ref.watch(tasksProvider(_tasksKey)).isSubmitting;

    return Scaffold(
      backgroundColor: AppColors.pageOf(context),
      appBar: AppBar(
        backgroundColor: AppColors.cardOf(context),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.headingOf(context)),
          onPressed: () => context.popOrGo(
            AppRoutePaths.teamTasks(
              workspaceId: widget.team.workspaceId,
              teamId: widget.team.id.toString(),
            ),
          ),
        ),
        title: Text(
          'Task Details',
          style: AppTextStyles.title.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (_canEditOrComplete(task) || _canDelete)
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') _openEdit(task);
                if (value == 'delete') _delete(task);
              },
              itemBuilder: (_) => [
                if (_canEditOrComplete(task))
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                if (_canDelete)
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      'Delete',
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.errorOf(context),
                      ),
                    ),
                  ),
              ],
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.borderOf(context)),
        ),
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              _HeaderCard(task: task),
              const SizedBox(height: AppSpacing.md),
              if (_canTransitionStatus(task) &&
                  TaskStatusWorkflow.availableTransitions(
                    task.status,
                  ).isNotEmpty)
                _SectionCard(
                  title: 'Status',
                  child: TaskStatusActions(
                    status: task.status,
                    enabled: !submitting,
                    completionBlocked:
                        TaskStatusWorkflow.completionBlockedByOpenPullRequest(
                          task,
                        ),
                    onTransition: (target) => _transitionStatus(task, target),
                  ),
                ),
              if (_canTransitionStatus(task) &&
                  TaskStatusWorkflow.availableTransitions(
                    task.status,
                  ).isNotEmpty)
                SizedBox(height: AppSpacing.md),
              _SectionCard(
                title: 'Description',
                child: Text(
                  task.description.isEmpty
                      ? 'No description'
                      : task.description,
                  style: AppTextStyles.body.copyWith(
                    color: task.description.isEmpty
                        ? AppColors.mutedOf(context)
                        : AppColors.headingOf(context),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _PullRequestSection(
                task: task,
                onOpenPr: () => _openUrl(task.linkedPr?.htmlUrl),
                onOpenIssue: () => _openUrl(task.htmlUrl),
              ),
              SizedBox(height: AppSpacing.md),
              _SectionCard(
                title: 'Activity',
                child: activitiesAsync.when(
                  data: (items) {
                    if (items.isEmpty) {
                      return Text(
                        'No activity yet',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.mutedOf(context),
                        ),
                      );
                    }
                    return Column(
                      children: [
                        for (var i = 0; i < items.length; i++) ...[
                          if (i > 0) Divider(height: 20),
                          _ActivityRow(activity: items[i]),
                        ],
                      ],
                    );
                  },
                  loading: () => Padding(
                    padding: const EdgeInsets.all(12),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.accentOf(context),
                      ),
                    ),
                  ),
                  error: (e, _) => Text(
                    failureMessage(
                      e,
                      fallback: 'Could not load activity. Please try again.',
                    ),
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.errorOf(context),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 40),
            ],
          ),
          if (submitting)
            ColoredBox(
              color: AppColors.scrimOverlay,
              child: Center(
                child: CircularProgressIndicator(
                  color: AppColors.accentOf(context),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final TasksEntity task;

  const _HeaderCard({required this.task});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: AppRadius.mdBorderRadius,
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            task.title,
            style: AppTextStyles.title.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.headingOf(context),
            ),
          ),
          SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chip(context, task.priority.name.toUpperCase()),
              _chip(context, _statusLabel(task.status)),
              if (task.dueDate != null)
                _chip(
                  context,
                  'Due ${DateFormat.yMMMd().format(task.dueDate!)}',
                  color: task.isOverdue ? AppColors.errorOf(context) : null,
                ),
              if (task.milestone != null && task.milestone!.isNotEmpty)
                _chip(context, task.milestone!),
            ],
          ),
          if (task.assignees.isNotEmpty) ...[
            SizedBox(height: 12),
            Text(
              'Assignees',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.mutedOf(context),
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: task.assignees
                  .map(
                    (a) => Chip(
                      label: Text(
                        '@${a.githubUsername}',
                        style: AppTextStyles.caption.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.headingOf(context),
                        ),
                      ),
                      backgroundColor: AppColors.secondaryContainerOf(context),
                      side: BorderSide(color: AppColors.borderOf(context)),
                      visualDensity: VisualDensity.compact,
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, String label, {Color? color}) {
    final accent = color ?? AppColors.accentOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.16),
        borderRadius: AppRadius.smBorderRadius,
      ),
      child: Text(
        label,
        style: AppTextStyles.caption.copyWith(
          fontWeight: FontWeight.w700,
          color: accent,
        ),
      ),
    );
  }

  String _statusLabel(TaskStatus status) => TaskStatusWorkflow.label(status);
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: AppRadius.mdBorderRadius,
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.headingOf(context),
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _PullRequestSection extends StatelessWidget {
  final TasksEntity task;
  final VoidCallback onOpenPr;
  final VoidCallback onOpenIssue;

  const _PullRequestSection({
    required this.task,
    required this.onOpenPr,
    required this.onOpenIssue,
  });

  @override
  Widget build(BuildContext context) {
    final pr = task.linkedPr;
    return _SectionCard(
      title: 'Pull Request',
      child: pr == null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No pull request yet',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.mutedOf(context),
                  ),
                ),
                if (task.htmlUrl != null && task.htmlUrl!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: onOpenIssue,
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: Text('Open issue on GitHub'),
                  ),
                ],
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      pr.merged
                          ? Icons.merge_type_rounded
                          : Icons.call_merge_rounded,
                      color: pr.merged
                          ? AppColors.accentOf(context)
                          : (pr.isOpen
                                ? AppColors.successOf(context)
                                : AppColors.mutedOf(context)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        pr.title.isEmpty ? 'PR #${pr.number}' : pr.title,
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 6),
                Text(
                  pr.merged
                      ? 'Merged · #${pr.number}'
                      : '${pr.state} · #${pr.number}',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.mutedOf(context),
                  ),
                ),
                if (pr.authorLogin.isNotEmpty) ...[
                  SizedBox(height: 4),
                  Text(
                    'by @${pr.authorLogin}',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.mutedOf(context),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: onOpenPr,
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: const Text('View on GitHub'),
                ),
              ],
            ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  final TaskActivityEntity activity;

  const _ActivityRow({required this.activity});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: AppColors.accentSoftOf(context),
          child: Text(
            activity.actorLogin.isNotEmpty
                ? activity.actorLogin[0].toUpperCase()
                : '?',
            style: AppTextStyles.caption.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.accentOf(context),
            ),
          ),
        ),
        SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                text: TextSpan(
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.headingOf(context),
                    fontSize: 13,
                  ),
                  children: [
                    TextSpan(
                      text: activity.actorLogin,
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.headingOf(context),
                        fontSize: 13,
                      ),
                    ),
                    TextSpan(text: ' ${activity.message}'),
                  ],
                ),
              ),
              SizedBox(height: 2),
              Text(
                DateFormat.yMMMd().add_jm().format(activity.createdAt),
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.mutedOf(context),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

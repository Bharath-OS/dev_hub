import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/core/utils/show_alert_dialog.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:dev_hub/features/task_management/presentation/create_task_bottom_sheet.dart';
import 'package:dev_hub/features/task_management/providers/tasks_provider.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:dev_hub/shared/presentation/widgets/snack_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class TeamTasksScreen extends ConsumerStatefulWidget {
  final TeamEntity team;

  const TeamTasksScreen({super.key, required this.team});

  @override
  ConsumerState<TeamTasksScreen> createState() => _TeamTasksScreenState();
}

class _TeamTasksScreenState extends ConsumerState<TeamTasksScreen> {
  String get _tasksKey => teamTasksKey(
        workspaceId: widget.team.workspaceId,
        teamId: widget.team.id.toString(),
      );

  String get _owner => widget.team.resolvedOwner;

  String get _repo => widget.team.resolvedRepo;

  bool get _isDeveloper {
    final auth = context.read<AuthBloc>().state;
    return auth is AuthenticatedState &&
        AccessControl.isOrgMember(auth.user.currentRole);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(tasksProvider(_tasksKey).notifier).loadTasks(
            owner: _owner,
            repo: _repo,
          );
    });
  }

  void _openCreateTaskSheet() {
    CustomBottomSheet.show(
      context: context,
      child: CreateTaskBottomSheet(team: widget.team),
    );
  }

  void _openEditTaskSheet(TasksEntity task) {
    CustomBottomSheet.show(
      context: context,
      child: CreateTaskBottomSheet(team: widget.team, task: task),
    );
  }

  Future<void> _markTaskComplete(TasksEntity task) async {
    if (task.status == TaskStatus.done) {
      CustomSnackBar.show(
        context: context,
        message: 'Task is already completed',
        color: AppColors.info,
      );
      return;
    }

    final success = await ref.read(tasksProvider(_tasksKey).notifier).updateTask(
          UpdateIssueParams(
            issueId: task.id,
            owner: _owner,
            repo: _repo,
            workspaceId: widget.team.workspaceId,
            teamId: widget.team.id.toString(),
            state: 'closed',
            stateReason: 'completed',
          ),
        );

    if (!mounted) return;

    if (success) {
      CustomSnackBar.show(
        context: context,
        message: 'Task marked complete — GitHub issue closed',
        color: AppColors.success,
      );
    } else {
      final error = ref.read(tasksProvider(_tasksKey)).error ??
          'Failed to mark task complete';
      CustomSnackBar.show(
        context: context,
        message: error,
        color: AppColors.error,
      );
    }
  }

  Future<void> _confirmDeleteTask(TasksEntity task) async {
    final confirmed = await showAlertDialog(
      context: context,
      title: 'Delete Task',
      description:
          'This will close the GitHub issue as not planned and remove it from DevHub. Continue?',
    );
    if (confirmed != true || !mounted) return;

    final success =
        await ref.read(tasksProvider(_tasksKey).notifier).deleteTask(
              DeleteIssueParams(
                issueId: task.id,
                workspaceId: widget.team.workspaceId,
                teamId: widget.team.id.toString(),
                owner: _owner,
                repo: _repo,
              ),
            );

    if (!mounted) return;

    if (success) {
      CustomSnackBar.show(
        context: context,
        message: 'Issue closed as not planned and removed from DevHub',
        color: AppColors.success,
      );
    } else {
      final error =
          ref.read(tasksProvider(_tasksKey)).error ?? 'Failed to delete task';
      CustomSnackBar.show(
        context: context,
        message: error,
        color: AppColors.error,
      );
    }
  }

  Future<void> _refresh() async {
    await ref.read(tasksProvider(_tasksKey).notifier).loadTasks(
          owner: _owner,
          repo: _repo,
        );
  }

  @override
  Widget build(BuildContext context) {
    final tasksState = ref.watch(tasksProvider(_tasksKey));
    final teamName = widget.team.name.isNotEmpty ? widget.team.name : 'Team';
    final openCount = tasksState.tasks
        .where((t) => t.status != TaskStatus.done)
        .length;

    return Scaffold(
      backgroundColor: AppColors.surfaceContainerLow,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tasks',
              style: AppTextStyles.title.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            Text(
              teamName,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.mutedTextColor,
              ),
            ),
          ],
        ),
        actions: [
          if (tasksState.tasks.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.md),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryFixed,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$openCount open',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.border),
        ),
      ),
      floatingActionButton: _isDeveloper
          ? null
          : FloatingActionButton.extended(
        onPressed: tasksState.isSubmitting ? null : _openCreateTaskSheet,
        backgroundColor: AppColors.primaryContainer,
        foregroundColor: AppColors.onPrimary,
        elevation: 2,
        icon: const Icon(Icons.add_task_rounded),
        label: const Text('Create Task'),
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            color: AppColors.primary,
            onRefresh: _refresh,
            child: _buildBody(tasksState),
          ),
          if (tasksState.isSubmitting)
            const ColoredBox(
              color: Color(0x33000000),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBody(TasksState tasksState) {
    if (tasksState.isLoading && tasksState.tasks.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (tasksState.error != null && tasksState.tasks.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.25),
          const Icon(Icons.error_outline, size: 48, color: AppColors.error),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Text(
              tasksState.error!,
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(color: AppColors.error),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: TextButton(
              onPressed: _refresh,
              child: const Text('Retry'),
            ),
          ),
        ],
      );
    }

    if (tasksState.tasks.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.2),
          Center(
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.primaryFixed,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(
                Icons.assignment_outlined,
                size: 36,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'No tasks yet',
            textAlign: TextAlign.center,
            style: AppTextStyles.title.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.headingTextColor,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Create a task to track work for this team.',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.mutedTextColor,
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        100,
      ),
      itemCount: tasksState.tasks.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        final task = tasksState.tasks[index];
        return _TaskListTile(
          task: task,
          onEdit: () => _openEditTaskSheet(task),
          onComplete: () => _markTaskComplete(task),
          onDelete: () => _confirmDeleteTask(task),
        );
      },
    );
  }
}

class _TaskListTile extends StatelessWidget {
  final TasksEntity task;
  final VoidCallback onEdit;
  final VoidCallback onComplete;
  final VoidCallback onDelete;

  const _TaskListTile({
    required this.task,
    required this.onEdit,
    required this.onComplete,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final priorityStyle = _priorityStyle(task.priority);
    final statusLabel = _statusLabel(task.status);
    final dateLabel = DateFormat('MMM d, yyyy').format(task.createdAt);
    final assigneeLabel = task.assignees.isEmpty
        ? 'Unassigned'
        : task.assignees.length == 1
            ? task.assignees.first.memberName
            : '${task.assignees.first.memberName} +${task.assignees.length - 1}';

    return Material(
      color: AppColors.white,
      borderRadius: AppRadius.mdBorderRadius,
      child: InkWell(
        onTap: onEdit,
        borderRadius: AppRadius.mdBorderRadius,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: AppRadius.mdBorderRadius,
            border: Border.all(color: AppColors.border),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 4,
                  decoration: BoxDecoration(
                    color: priorityStyle.accent,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(AppRadius.md),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                task.title,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.onSurface,
                                ),
                              ),
                            ),
                            PopupMenuButton<String>(
                              padding: EdgeInsets.zero,
                              icon: const Icon(
                                Icons.more_vert,
                                size: 20,
                                color: AppColors.mutedTextColor,
                              ),
                              onSelected: (value) {
                                if (value == 'edit') {
                                  onEdit();
                                } else if (value == 'complete') {
                                  onComplete();
                                } else if (value == 'delete') {
                                  onDelete();
                                }
                              },
                              itemBuilder: (context) => [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Row(
                                    children: [
                                      const Icon(Icons.edit_outlined, size: 18),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Edit',
                                        style: AppTextStyles.caption.copyWith(
                                          color: AppColors.headingTextColor,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (task.status != TaskStatus.done)
                                  PopupMenuItem(
                                    value: 'complete',
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.check_circle_outline,
                                          size: 18,
                                          color: AppColors.success,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Mark as complete',
                                          style: AppTextStyles.caption.copyWith(
                                            color: AppColors.headingTextColor,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.delete_outline,
                                        size: 18,
                                        color: AppColors.error,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Delete',
                                        style: AppTextStyles.caption.copyWith(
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
                        if (task.description.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            task.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.mutedTextColor,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _MetaChip(
                              icon: Icons.flag_outlined,
                              label: priorityStyle.label,
                              foreground: priorityStyle.accent,
                              background: priorityStyle.background,
                            ),
                            _MetaChip(
                              icon: Icons.person_outline,
                              label: assigneeLabel,
                            ),
                            _MetaChip(
                              icon: Icons.circle,
                              label: statusLabel,
                            ),
                            if (task.milestone != null &&
                                task.milestone!.isNotEmpty)
                              _MetaChip(
                                icon: Icons.timeline_outlined,
                                label: task.milestone!,
                              ),
                            _MetaChip(
                              icon: Icons.calendar_today_outlined,
                              label: dateLabel,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _statusLabel(TaskStatus status) {
    switch (status) {
      case TaskStatus.todo:
        return 'To Do';
      case TaskStatus.inProgress:
        return 'In Progress';
      case TaskStatus.inReview:
        return 'In Review';
      case TaskStatus.done:
        return 'Done';
    }
  }

  _PriorityChipStyle _priorityStyle(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.critical:
        return const _PriorityChipStyle(
          label: 'Critical',
          accent: Color(0xFFDC2626),
          background: Color(0xFFFEE2E2),
        );
      case TaskPriority.high:
        return const _PriorityChipStyle(
          label: 'High',
          accent: Color(0xFFF59E0B),
          background: Color(0xFFFEF3C7),
        );
      case TaskPriority.medium:
        return const _PriorityChipStyle(
          label: 'Medium',
          accent: Color(0xFF3B82F6),
          background: Color(0xFFDBEAFE),
        );
      case TaskPriority.low:
        return const _PriorityChipStyle(
          label: 'Low',
          accent: Color(0xFF9CA3AF),
          background: Color(0xFFF3F4F6),
        );
    }
  }
}

class _PriorityChipStyle {
  final String label;
  final Color accent;
  final Color background;

  const _PriorityChipStyle({
    required this.label,
    required this.accent,
    required this.background,
  });
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? foreground;
  final Color? background;

  const _MetaChip({
    required this.icon,
    required this.label,
    this.foreground,
    this.background,
  });

  @override
  Widget build(BuildContext context) {
    final fg = foreground ?? AppColors.headingTextColor;
    final bg = background ?? AppColors.surfaceContainerLow;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.smBorderRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: foreground ?? AppColors.mutedTextColor),
          const SizedBox(width: 4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 140),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

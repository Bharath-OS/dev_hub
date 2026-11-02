import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/utils/show_alert_dialog.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:dev_hub/features/task_management/presentation/create_task_bottom_sheet.dart';
import 'package:dev_hub/features/task_management/providers/tasks_provider.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:dev_hub/shared/presentation/widgets/snack_bar.dart';
import 'package:flutter/material.dart';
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

  String get _owner => widget.team.orgName;

  String get _repo => widget.team.githubRepoName.isNotEmpty
      ? widget.team.githubRepoName
      : widget.team.githubRepoFullName.split('/').last;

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

  Future<void> _confirmDeleteTask(TasksEntity task) async {
    final confirmed = await showAlertDialog(
      context: context,
      title: 'Delete Task',
      description:
          'This will close the issue on GitHub and remove it from DevHub. Continue?',
    );
    if (confirmed != true || !mounted) return;

    final success = await ref.read(tasksProvider(_tasksKey).notifier).deleteTask(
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
        message: 'Task closed on GitHub and removed from DevHub',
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
    final teamName =
        widget.team.name.isNotEmpty ? widget.team.name : 'Team';

    return Scaffold(
      backgroundColor: AppColors.background,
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
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.border),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: tasksState.isSubmitting ? null : _openCreateTaskSheet,
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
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
          Icon(Icons.error_outline, size: 48, color: AppColors.error),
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
          SizedBox(height: MediaQuery.of(context).size.height * 0.22),
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.primaryFixed,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.assignment_outlined,
                size: 34,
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
          onDelete: () => _confirmDeleteTask(task),
        );
      },
    );
  }
}

class _TaskListTile extends StatelessWidget {
  final TasksEntity task;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TaskListTile({
    required this.task,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final priorityStyle = _priorityStyle(task.priority);
    final statusLabel = _statusLabel(task.status);
    final dateLabel = DateFormat('MMM d, yyyy').format(task.createdAt);
    final assignee = task.assignees.isNotEmpty
        ? task.assignees.first.memberName
        : 'Unassigned';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppRadius.mdBorderRadius,
        border: Border.all(color: AppColors.border),
      ),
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
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: priorityStyle.background,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(color: priorityStyle.accent),
                ),
                child: Text(
                  priorityStyle.label,
                  style: AppTextStyles.caption.copyWith(
                    fontWeight: FontWeight.w700,
                    color: priorityStyle.accent,
                    fontSize: 11,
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
            const SizedBox(height: AppSpacing.xs),
            Text(
              task.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.mutedTextColor,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              _MetaChip(icon: Icons.person_outline, label: assignee),
              _MetaChip(icon: Icons.flag_outlined, label: statusLabel),
              if (task.milestone != null && task.milestone!.isNotEmpty)
                _MetaChip(
                  icon: Icons.timeline_outlined,
                  label: task.milestone!,
                ),
              _MetaChip(icon: Icons.calendar_today_outlined, label: dateLabel),
            ],
          ),
        ],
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

  const _MetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: AppRadius.smBorderRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.mutedTextColor),
          const SizedBox(width: 4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 140),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.headingTextColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

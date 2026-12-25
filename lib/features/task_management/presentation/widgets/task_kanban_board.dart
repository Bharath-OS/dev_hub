import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/kanban_board.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';
import 'package:material_ui/material_ui.dart';

class TaskKanbanBoard extends StatelessWidget {
  final List<TasksEntity> tasks;
  final bool Function(TasksEntity task) canMove;
  final ValueChanged<TasksEntity> onOpen;
  final void Function(TasksEntity task, TaskStatus target) onMove;
  final ValueChanged<String>? onRejected;

  const TaskKanbanBoard({
    super.key,
    required this.tasks,
    required this.canMove,
    required this.onOpen,
    required this.onMove,
    this.onRejected,
  });

  void _handleMove(TasksEntity task, TaskStatus target) {
    if (!canMove(task)) {
      onRejected?.call('You cannot move this task.');
      return;
    }
    final result = KanbanBoard.evaluateMove(task: task, target: target);
    if (result.ignored) return;
    if (!result.isAllowed) {
      onRejected?.call(result.message);
      return;
    }
    onMove(task, target);
  }

  @override
  Widget build(BuildContext context) {
    final grouped = KanbanBoard.group(tasks);

    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      itemCount: KanbanBoard.columns.length,
      separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
      itemBuilder: (context, index) {
        final status = KanbanBoard.columns[index];
        return _KanbanColumn(
          status: status,
          tasks: grouped[status] ?? const [],
          canMove: canMove,
          onOpen: onOpen,
          onMove: _handleMove,
        );
      },
    );
  }
}

class _KanbanColumn extends StatelessWidget {
  final TaskStatus status;
  final List<TasksEntity> tasks;
  final bool Function(TasksEntity task) canMove;
  final ValueChanged<TasksEntity> onOpen;
  final void Function(TasksEntity task, TaskStatus target) onMove;

  const _KanbanColumn({
    required this.status,
    required this.tasks,
    required this.canMove,
    required this.onOpen,
    required this.onMove,
  });

  @override
  Widget build(BuildContext context) {
    return DragTarget<TasksEntity>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (details) => onMove(details.data, status),
      builder: (context, candidate, rejected) {
        final hovering = candidate.isNotEmpty;
        return Container(
          key: Key('kanban-column-${status.name}'),
          width: 240,
          decoration: BoxDecoration(
            color: hovering
                ? AppColors.primaryFixed
                : AppColors.cardOf(context),
            borderRadius: AppRadius.mdBorderRadius,
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        KanbanBoard.columnLabel(status),
                        style: AppTextStyles.title.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.headingOf(context),
                        ),
                      ),
                    ),
                    Text(
                      '${tasks.length}',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.mutedOf(context),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (status == TaskStatus.closed)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: Text(
                    'Set when a linked pull request is merged.',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.mutedOf(context),
                      fontSize: 11,
                    ),
                  ),
                ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                  itemCount: tasks.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final task = tasks[index];
                    return _KanbanCard(
                      task: task,
                      canMove: canMove(task),
                      onOpen: () => onOpen(task),
                      onMove: (target) => onMove(task, target),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _KanbanCard extends StatelessWidget {
  final TasksEntity task;
  final bool canMove;
  final VoidCallback onOpen;
  final ValueChanged<TaskStatus> onMove;

  const _KanbanCard({
    required this.task,
    required this.canMove,
    required this.onOpen,
    required this.onMove,
  });

  @override
  Widget build(BuildContext context) {
    final card = Material(
      key: Key('kanban-card-${task.id}'),
      color: AppColors.pageOf(context),
      borderRadius: AppRadius.smBorderRadius,
      child: InkWell(
        onTap: onOpen,
        borderRadius: AppRadius.smBorderRadius,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  task.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.headingOf(context),
                  ),
                ),
              ),
              if (canMove)
                PopupMenuButton<TaskStatus>(
                  key: Key('kanban-move-${task.id}'),
                  tooltip: 'Move task',
                  onSelected: onMove,
                  itemBuilder: (context) {
                    return TaskStatusWorkflow.availableTransitions(task.status)
                        .map(
                          (target) => PopupMenuItem(
                            value: target,
                            child: Text(
                              TaskStatusWorkflow.actionLabel(
                                task.status,
                                target,
                              ),
                            ),
                          ),
                        )
                        .toList();
                  },
                  icon: Icon(
                    Icons.more_vert,
                    size: 18,
                    color: AppColors.mutedOf(context),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (!canMove) return card;

    return LongPressDraggable<TasksEntity>(
      data: task,
      feedback: Material(
        elevation: 4,
        borderRadius: AppRadius.smBorderRadius,
        child: SizedBox(
          width: 200,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Text(
              task.title,
              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.4, child: card),
      child: card,
    );
  }
}

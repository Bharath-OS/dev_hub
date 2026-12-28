import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/kanban_board.dart';
import 'package:dev_hub/features/task_management/domain/kanban_focus.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_status_filter.dart';
import 'package:material_ui/material_ui.dart';

/// Horizontal Kanban board. Filter chips scroll/highlight — they never hide tasks.
class TaskKanbanBoard extends StatefulWidget {
  /// Bottom inset so the Create Task FAB does not cover the last card.
  static const double columnListBottomPadding =
      AppHeights.fabHeight + AppSpacing.md;

  final List<TasksEntity> tasks;
  final TaskListFilter focusFilter;
  final bool Function(TasksEntity task) canMove;
  final ValueChanged<TasksEntity> onOpen;
  final void Function(TasksEntity task, TaskStatus target) onMove;
  final ValueChanged<String>? onRejected;
  final VoidCallback? onOverdueEmpty;

  const TaskKanbanBoard({
    super.key,
    required this.tasks,
    this.focusFilter = TaskListFilter.all,
    required this.canMove,
    required this.onOpen,
    required this.onMove,
    this.onRejected,
    this.onOverdueEmpty,
  });

  @override
  State<TaskKanbanBoard> createState() => _TaskKanbanBoardState();
}

class _TaskKanbanBoardState extends State<TaskKanbanBoard> {
  final ScrollController _scrollController = ScrollController();
  final Map<TaskStatus, GlobalKey> _columnKeys = {
    for (final status in KanbanBoard.columns) status: GlobalKey(),
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyFocus());
  }

  @override
  void didUpdateWidget(covariant TaskKanbanBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusFilter != widget.focusFilter ||
        oldWidget.tasks != widget.tasks) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _applyFocus());
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _applyFocus() {
    if (!mounted) return;
    final target = KanbanFocus.scrollTarget(
      filter: widget.focusFilter,
      tasks: widget.tasks,
    );
    if (target == null) {
      if (widget.focusFilter == TaskListFilter.overdue) {
        widget.onOverdueEmpty?.call();
      }
      return;
    }
    final ctx = _columnKeys[target]?.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      alignment: 0.0,
    );
  }

  void _handleMove(TasksEntity task, TaskStatus target) {
    if (!widget.canMove(task)) {
      widget.onRejected?.call('You cannot move this task.');
      return;
    }
    final result = KanbanBoard.evaluateMove(task: task, target: target);
    if (result.ignored) return;
    if (!result.isAllowed) {
      widget.onRejected?.call(result.message);
      return;
    }
    widget.onMove(task, target);
  }

  @override
  Widget build(BuildContext context) {
    final grouped = KanbanBoard.group(widget.tasks);
    final highlightedColumns = KanbanFocus.highlightedColumns(
      widget.focusFilter,
    );

    // Row (not ListView.builder) so every column stays mounted — required for
    // GlobalKey scroll targets and chip highlight on narrow viewports.
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          key: const Key('kanban-board-scroll'),
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.lg,
          ),
          child: SizedBox(
            height: constraints.maxHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < KanbanBoard.columns.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.sm),
                  _KanbanColumn(
                    key: _columnKeys[KanbanBoard.columns[i]],
                    status: KanbanBoard.columns[i],
                    tasks: grouped[KanbanBoard.columns[i]] ?? const [],
                    highlighted: highlightedColumns.contains(
                      KanbanBoard.columns[i],
                    ),
                    focusFilter: widget.focusFilter,
                    canMove: widget.canMove,
                    onOpen: widget.onOpen,
                    onMove: _handleMove,
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _KanbanColumn extends StatelessWidget {
  final TaskStatus status;
  final List<TasksEntity> tasks;
  final bool highlighted;
  final TaskListFilter focusFilter;
  final bool Function(TasksEntity task) canMove;
  final ValueChanged<TasksEntity> onOpen;
  final void Function(TasksEntity task, TaskStatus target) onMove;

  const _KanbanColumn({
    super.key,
    required this.status,
    required this.tasks,
    required this.highlighted,
    required this.focusFilter,
    required this.canMove,
    required this.onOpen,
    required this.onMove,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = highlighted
        ? AppColors.accentOf(context)
        : AppColors.borderOf(context);
    final fillColor = highlighted
        ? AppColors.pillOf(context)
        : AppColors.cardOf(context);

    return DragTarget<TasksEntity>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (details) => onMove(details.data, status),
      builder: (context, candidate, rejected) {
        final hovering = candidate.isNotEmpty;
        return Container(
          key: Key('kanban-column-${status.name}'),
          width: 240,
          decoration: BoxDecoration(
            color: hovering ? AppColors.pillOf(context) : fillColor,
            borderRadius: AppRadius.mdBorderRadius,
            border: Border.all(
              color: hovering ? AppColors.accentOf(context) : borderColor,
              width: highlighted || hovering ? 2 : 1,
            ),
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
              Expanded(
                child: tasks.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(
                          12,
                          8,
                          12,
                          TaskKanbanBoard.columnListBottomPadding,
                        ),
                        child: Text(
                          'No tasks',
                          key: Key('kanban-empty-${status.name}'),
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.mutedOf(context),
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          8,
                          0,
                          8,
                          TaskKanbanBoard.columnListBottomPadding,
                        ),
                        itemCount: tasks.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final task = tasks[index];
                          return _KanbanCard(
                            task: task,
                            highlighted: KanbanFocus.isCardHighlighted(
                              task,
                              focusFilter,
                            ),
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
  final bool highlighted;
  final bool canMove;
  final VoidCallback onOpen;
  final ValueChanged<TaskStatus> onMove;

  const _KanbanCard({
    required this.task,
    required this.highlighted,
    required this.canMove,
    required this.onOpen,
    required this.onMove,
  });

  @override
  Widget build(BuildContext context) {
    final card = Material(
      key: Key('kanban-card-${task.id}'),
      color: highlighted
          ? AppColors.warningContainerOf(context)
          : AppColors.pageOf(context),
      borderRadius: AppRadius.smBorderRadius,
      child: InkWell(
        onTap: onOpen,
        borderRadius: AppRadius.smBorderRadius,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: AppRadius.smBorderRadius,
            border: Border.all(
              color: highlighted ? AppColors.warningOf(context) : AppColors.borderOf(context),
              width: highlighted ? 2 : 1,
            ),
          ),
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
                      return TaskStatusWorkflow.availableTransitions(
                            task.status,
                          )
                          .where((target) => target != TaskStatus.closed)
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

import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/kanban_board.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_status_filter.dart';

/// Pure rules for Kanban chip scroll-and-highlight (chips never hide tasks).
class KanbanFocus {
  KanbanFocus._();

  /// Columns that should show the chip highlight border/tint.
  static Set<TaskStatus> highlightedColumns(TaskListFilter filter) {
    return switch (filter) {
      TaskListFilter.all => const {},
      // Same Open set as chip counts and List filter.
      TaskListFilter.open => TaskOpenPredicate.openColumns,
      TaskListFilter.completed => {TaskStatus.completed},
      // Overdue highlights cards, not whole columns.
      TaskListFilter.overdue => const {},
    };
  }

  /// Whether a task card should be highlighted for [filter].
  static bool isCardHighlighted(TasksEntity task, TaskListFilter filter) {
    if (filter != TaskListFilter.overdue) return false;
    return task.isOverdue;
  }

  /// Column to scroll into view for [filter], or null when none (e.g. no overdue).
  static TaskStatus? scrollTarget({
    required TaskListFilter filter,
    required List<TasksEntity> tasks,
  }) {
    return switch (filter) {
      TaskListFilter.all => KanbanBoard.columns.first,
      TaskListFilter.open =>
        _firstOpenColumnWithCards(tasks) ?? TaskStatus.created,
      TaskListFilter.completed => TaskStatus.completed,
      TaskListFilter.overdue => _firstColumnWithOverdue(tasks),
    };
  }

  static TaskStatus? _firstOpenColumnWithCards(List<TasksEntity> tasks) {
    for (final column in KanbanBoard.columns) {
      if (!TaskOpenPredicate.matchesStatus(column)) continue;
      for (final task in tasks) {
        if (KanbanBoard.columnFor(task.status) == column) return column;
      }
    }
    return null;
  }

  static TaskStatus? _firstColumnWithOverdue(List<TasksEntity> tasks) {
    final overdue = tasks.where((t) => t.isOverdue).toList();
    if (overdue.isEmpty) return null;
    for (final column in KanbanBoard.columns) {
      for (final task in overdue) {
        if (KanbanBoard.columnFor(task.status) == column) return column;
      }
    }
    return null;
  }
}

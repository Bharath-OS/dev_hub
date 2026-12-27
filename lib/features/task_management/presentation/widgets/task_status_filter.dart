import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/kanban_board.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';

enum TaskListFilter { all, open, completed, overdue }

/// Shared Open definition for chip counts, List filtering, and Kanban highlight.
///
/// Open = every non-completed status (Created, Started, In Progress). Legacy
/// Closed is finished and never Open.
class TaskOpenPredicate {
  TaskOpenPredicate._();

  static bool matchesStatus(TaskStatus status) =>
      !TaskStatusWorkflow.isFinished(status);

  static bool matchesTask(TasksEntity task) => matchesStatus(task.status);

  /// Kanban columns that belong to Open (excludes Completed).
  static Set<TaskStatus> get openColumns => {
    for (final column in KanbanBoard.columns)
      if (matchesStatus(column)) column,
  };
}

extension TaskListFilterX on TaskListFilter {
  String get label => switch (this) {
    TaskListFilter.all => 'All',
    TaskListFilter.open => 'Open',
    TaskListFilter.completed => 'Completed',
    TaskListFilter.overdue => 'Overdue',
  };

  bool matches(TasksEntity task) {
    switch (this) {
      case TaskListFilter.all:
        return true;
      case TaskListFilter.open:
        return TaskOpenPredicate.matchesTask(task);
      case TaskListFilter.completed:
        return task.isFinished;
      case TaskListFilter.overdue:
        return task.isOverdue;
    }
  }
}

int countForFilter(List<TasksEntity> tasks, TaskListFilter filter) {
  return tasks.where(filter.matches).length;
}

List<TasksEntity> applyTaskFilters({
  required List<TasksEntity> tasks,
  required TaskListFilter statusFilter,
  String? workspaceId,
}) {
  return tasks.where((task) {
    if (!statusFilter.matches(task)) return false;
    if (workspaceId != null &&
        workspaceId.isNotEmpty &&
        task.workspaceId != workspaceId) {
      return false;
    }
    return true;
  }).toList();
}

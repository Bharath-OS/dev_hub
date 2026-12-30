import 'package:dev_hub/core/utils/calendar_date.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';

enum WorkspaceTaskSort {
  dueDate('Due date'),
  priority('Priority'),
  newest('Newest');

  final String label;
  const WorkspaceTaskSort(this.label);
}

/// Picks the few open tasks shown on the workspace Tasks tab.
class WorkspaceFocusTasks {
  WorkspaceFocusTasks._();

  static const int limit = 5;

  /// The [limit] open tasks with the earliest due dates, so overdue tasks
  /// come first. Tasks without a due date fill any remaining slots, most
  /// recently created first. [sort] only reorders that selection.
  static List<TasksEntity> select(
    Iterable<TasksEntity> tasks, {
    WorkspaceTaskSort sort = WorkspaceTaskSort.dueDate,
  }) {
    final selected =
        (tasks.where((t) => !t.isFinished).toList()..sort(_byDueDate))
            .take(limit)
            .toList();
    switch (sort) {
      case WorkspaceTaskSort.dueDate:
        break;
      case WorkspaceTaskSort.priority:
        selected.sort((a, b) {
          final order = a.priority.index.compareTo(b.priority.index);
          return order != 0 ? order : _byDueDate(a, b);
        });
      case WorkspaceTaskSort.newest:
        selected.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    return selected;
  }

  static int _byDueDate(TasksEntity a, TasksEntity b) {
    final aDue = a.dueDate;
    final bDue = b.dueDate;
    if (aDue != null && bDue == null) return -1;
    if (aDue == null && bDue != null) return 1;
    if (aDue != null && bDue != null) {
      final order = CalendarDate.dayOf(
        aDue,
      ).compareTo(CalendarDate.dayOf(bDue));
      if (order != 0) return order;
      final priority = a.priority.index.compareTo(b.priority.index);
      if (priority != 0) return priority;
    }
    return b.createdAt.compareTo(a.createdAt);
  }
}

import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';

enum TaskListFilter { all, open, completed, overdue }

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
        return task.status != TaskStatus.done;
      case TaskListFilter.completed:
        return task.status == TaskStatus.done;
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

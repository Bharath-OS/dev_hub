import 'package:dev_hub/core/utils/calendar_date.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';

/// Workspace Tasks tab groups, optionally limited to one team.
class WorkspaceTaskGroups {
  final List<TasksEntity> overdue;
  final List<TasksEntity> upcoming;
  final List<TasksEntity> completed;

  const WorkspaceTaskGroups({
    required this.overdue,
    required this.upcoming,
    required this.completed,
  });

  bool get isEmpty =>
      overdue.isEmpty && upcoming.isEmpty && completed.isEmpty;

  /// [teamId] null keeps every team. Open tasks sort by due date.
  /// Completed tasks sort newest first.
  static WorkspaceTaskGroups from(
    Iterable<TasksEntity> tasks, {
    int? teamId,
    DateTime? now,
  }) {
    final clock = now ?? DateTime.now();
    final scoped = teamId == null
        ? tasks.toList()
        : tasks.where((task) => task.teamId == teamId).toList();

    final overdue = scoped.where((task) => task.isOverdueAt(clock)).toList()
      ..sort(_byDueDate);
    final upcoming =
        scoped
            .where((task) => !task.isFinished && !task.isOverdueAt(clock))
            .toList()
          ..sort(_byDueDate);
    final completed = scoped.where((task) => task.isFinished).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return WorkspaceTaskGroups(
      overdue: overdue,
      upcoming: upcoming,
      completed: completed,
    );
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

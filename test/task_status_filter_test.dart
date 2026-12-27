import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_status_filter.dart';
import 'package:flutter_test/flutter_test.dart';

TasksEntity _task(String id, TaskStatus status, {DateTime? dueDate}) {
  return TasksEntity(
    id: id,
    title: id,
    description: '',
    assignees: const [],
    priority: TaskPriority.medium,
    workspaceId: 'ws',
    teamId: 1,
    status: status,
    createdAt: DateTime.utc(2026, 1, 1),
    dueDate: dueDate,
  );
}

void main() {
  group('TaskListFilter', () {
    final today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );
    final yesterday = today.subtract(const Duration(days: 1));
    final tomorrow = today.add(const Duration(days: 1));

    final tasks = [
      _task('created', TaskStatus.created),
      _task('started', TaskStatus.started, dueDate: tomorrow),
      _task('progress', TaskStatus.inProgress, dueDate: yesterday),
      _task('completed', TaskStatus.completed, dueDate: yesterday),
      _task('legacy-closed', TaskStatus.closed, dueDate: yesterday),
      _task('due-today', TaskStatus.created, dueDate: today),
      _task('no-due', TaskStatus.started),
    ];

    test('All matches every task', () {
      expect(countForFilter(tasks, TaskListFilter.all), tasks.length);
      expect(
        applyTaskFilters(
          tasks: tasks,
          statusFilter: TaskListFilter.all,
        ).map((t) => t.id),
        tasks.map((t) => t.id),
      );
    });

    test('Open excludes completed and legacy Closed', () {
      final filtered = applyTaskFilters(
        tasks: tasks,
        statusFilter: TaskListFilter.open,
      );
      expect(filtered.map((t) => t.id).toSet(), {
        'created',
        'started',
        'progress',
        'due-today',
        'no-due',
      });
      expect(countForFilter(tasks, TaskListFilter.open), 5);
    });

    test('Open chip count, list filter, and predicate stay aligned', () {
      expect(
        countForFilter(tasks, TaskListFilter.open),
        tasks.where(TaskOpenPredicate.matchesTask).length,
      );
      for (final task in tasks) {
        expect(
          TaskListFilter.open.matches(task),
          TaskOpenPredicate.matchesTask(task),
        );
      }
      expect(TaskOpenPredicate.openColumns, {
        TaskStatus.created,
        TaskStatus.started,
        TaskStatus.inProgress,
      });
    });

    test('Completed includes legacy Closed and excludes open tasks', () {
      final filtered = applyTaskFilters(
        tasks: tasks,
        statusFilter: TaskListFilter.completed,
      );
      expect(filtered.map((t) => t.id).toSet(), {'completed', 'legacy-closed'});
      expect(countForFilter(tasks, TaskListFilter.completed), 2);
    });

    test('Overdue is only open tasks with due date before today', () {
      final filtered = applyTaskFilters(
        tasks: tasks,
        statusFilter: TaskListFilter.overdue,
      );
      expect(filtered.map((t) => t.id).toList(), ['progress']);
      expect(countForFilter(tasks, TaskListFilter.overdue), 1);
    });

    test('due today and missing due date are never overdue', () {
      expect(
        TaskListFilter.overdue.matches(_task('a', TaskStatus.created)),
        isFalse,
      );
      expect(
        TaskListFilter.overdue.matches(
          _task('b', TaskStatus.created, dueDate: today),
        ),
        isFalse,
      );
    });

    test('completed and legacy Closed are never overdue', () {
      expect(
        TaskListFilter.overdue.matches(
          _task('c', TaskStatus.completed, dueDate: yesterday),
        ),
        isFalse,
      );
      expect(
        TaskListFilter.overdue.matches(
          _task('d', TaskStatus.closed, dueDate: yesterday),
        ),
        isFalse,
      );
    });
  });
}

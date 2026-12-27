import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/kanban_board.dart';
import 'package:dev_hub/features/task_management/domain/kanban_focus.dart';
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
  final today = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );
  final yesterday = today.subtract(const Duration(days: 1));

  group('KanbanFocus', () {
    test('All highlights nothing and scrolls to first column', () {
      expect(KanbanFocus.highlightedColumns(TaskListFilter.all), isEmpty);
      expect(
        KanbanFocus.scrollTarget(filter: TaskListFilter.all, tasks: const []),
        KanbanBoard.columns.first,
      );
    });

    test(
      'Open highlights Created/Started/In Progress via shared predicate',
      () {
        expect(KanbanFocus.highlightedColumns(TaskListFilter.open), {
          TaskStatus.created,
          TaskStatus.started,
          TaskStatus.inProgress,
        });
        expect(
          KanbanFocus.highlightedColumns(TaskListFilter.open),
          TaskOpenPredicate.openColumns,
        );
        for (final status in KanbanFocus.highlightedColumns(
          TaskListFilter.open,
        )) {
          expect(TaskOpenPredicate.matchesStatus(status), isTrue);
        }
        expect(TaskOpenPredicate.matchesStatus(TaskStatus.completed), isFalse);
        expect(TaskOpenPredicate.matchesStatus(TaskStatus.closed), isFalse);
        expect(
          KanbanFocus.scrollTarget(
            filter: TaskListFilter.open,
            tasks: const [],
          ),
          TaskStatus.created,
        );
      },
    );

    test('Open scrolls to first open column that has cards', () {
      expect(
        KanbanFocus.scrollTarget(
          filter: TaskListFilter.open,
          tasks: [_task('only-progress', TaskStatus.inProgress)],
        ),
        TaskStatus.inProgress,
      );
      expect(
        KanbanFocus.scrollTarget(
          filter: TaskListFilter.open,
          tasks: [
            _task('started', TaskStatus.started),
            _task('progress', TaskStatus.inProgress),
          ],
        ),
        TaskStatus.started,
      );
      expect(
        KanbanFocus.scrollTarget(
          filter: TaskListFilter.open,
          tasks: [_task('done', TaskStatus.completed)],
        ),
        TaskStatus.created,
      );
    });

    test('Completed highlights Completed column only', () {
      expect(KanbanFocus.highlightedColumns(TaskListFilter.completed), {
        TaskStatus.completed,
      });
      expect(
        KanbanFocus.scrollTarget(
          filter: TaskListFilter.completed,
          tasks: const [],
        ),
        TaskStatus.completed,
      );
    });

    test('Overdue highlights cards and scrolls to first matching column', () {
      final tasks = [
        _task('created', TaskStatus.created),
        _task('late-progress', TaskStatus.inProgress, dueDate: yesterday),
        _task('late-created', TaskStatus.created, dueDate: yesterday),
        _task('done', TaskStatus.completed, dueDate: yesterday),
        _task('closed', TaskStatus.closed, dueDate: yesterday),
      ];

      expect(KanbanFocus.highlightedColumns(TaskListFilter.overdue), isEmpty);
      expect(
        KanbanFocus.isCardHighlighted(tasks[1], TaskListFilter.overdue),
        isTrue,
      );
      expect(
        KanbanFocus.isCardHighlighted(tasks[3], TaskListFilter.overdue),
        isFalse,
      );
      expect(
        KanbanFocus.isCardHighlighted(tasks[4], TaskListFilter.overdue),
        isFalse,
      );
      // Created comes before In Progress in column order.
      expect(
        KanbanFocus.scrollTarget(filter: TaskListFilter.overdue, tasks: tasks),
        TaskStatus.created,
      );
    });

    test('Overdue with no matching tasks returns null scroll target', () {
      expect(
        KanbanFocus.scrollTarget(
          filter: TaskListFilter.overdue,
          tasks: [_task('ok', TaskStatus.created, dueDate: today)],
        ),
        isNull,
      );
    });
  });
}

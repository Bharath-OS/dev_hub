import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/kanban_board.dart';
import 'package:flutter_test/flutter_test.dart';

TasksEntity _task(String id, TaskStatus status) {
  return TasksEntity(
    id: id,
    title: 'Task $id',
    description: '',
    assignees: const [],
    priority: TaskPriority.medium,
    workspaceId: 'ws',
    teamId: 1,
    status: status,
    createdAt: DateTime.utc(2026, 1, 1),
  );
}

void main() {
  group('KanbanBoard', () {
    test('columns exclude Closed; Closed maps into Completed', () {
      expect(KanbanBoard.columns, [
        TaskStatus.created,
        TaskStatus.started,
        TaskStatus.inProgress,
        TaskStatus.completed,
      ]);
      expect(KanbanBoard.columns.map(KanbanBoard.columnLabel).toList(), [
        'Created',
        'Started',
        'In Progress',
        'Completed',
      ]);
      expect(KanbanBoard.columnFor(TaskStatus.closed), TaskStatus.completed);
      expect(KanbanBoard.columnFor(TaskStatus.completed), TaskStatus.completed);
    });

    test('groups legacy Closed tasks into the Completed column', () {
      final grouped = KanbanBoard.group([
        _task('a', TaskStatus.created),
        _task('b', TaskStatus.inProgress),
        _task('c', TaskStatus.closed),
        _task('d', TaskStatus.created),
        _task('e', TaskStatus.completed),
      ]);

      expect(grouped.containsKey(TaskStatus.closed), isFalse);
      expect(grouped[TaskStatus.created]!.map((t) => t.id), ['a', 'd']);
      expect(grouped[TaskStatus.started], isEmpty);
      expect(grouped[TaskStatus.inProgress]!.single.id, 'b');
      expect(grouped[TaskStatus.completed]!.map((t) => t.id).toSet(), {
        'e',
        'c',
      });
    });

    test('allows the same manual moves as the status workflow', () {
      expect(
        KanbanBoard.evaluateMove(
          task: _task('a', TaskStatus.created),
          target: TaskStatus.started,
        ).isAllowed,
        isTrue,
      );
      expect(
        KanbanBoard.evaluateMove(
          task: _task('a', TaskStatus.started),
          target: TaskStatus.completed,
        ).isAllowed,
        isTrue,
      );
      expect(
        KanbanBoard.evaluateMove(
          task: _task('a', TaskStatus.completed),
          target: TaskStatus.started,
        ).isAllowed,
        isTrue,
      );
    });

    test('rejects completion while the linked pull request is open', () {
      final task = TasksEntity(
        id: 'a',
        title: 'Task a',
        description: '',
        assignees: const [],
        priority: TaskPriority.medium,
        workspaceId: 'ws',
        teamId: 1,
        status: TaskStatus.inProgress,
        createdAt: DateTime.utc(2026, 1, 1),
        linkedPr: const TaskLinkedPr(
          number: 4,
          htmlUrl: 'https://github.com/acme/app/pull/4',
          title: 'Fix',
          state: 'open',
          merged: false,
          authorLogin: 'sam',
        ),
      );
      final result = KanbanBoard.evaluateMove(
        task: task,
        target: TaskStatus.completed,
      );
      expect(result.isAllowed, isFalse);
      expect(
        result.message,
        'Close or merge the linked PR to mark this task as complete.',
      );
    });

    test('rejects skipping ahead and other illegal manual moves', () {
      final skipped = KanbanBoard.evaluateMove(
        task: _task('a', TaskStatus.created),
        target: TaskStatus.completed,
      );
      expect(skipped.isAllowed, isFalse);
      expect(skipped.message, contains('Created'));
      expect(skipped.message, contains('Completed'));

      final sameColumn = KanbanBoard.evaluateMove(
        task: _task('a', TaskStatus.started),
        target: TaskStatus.started,
      );
      expect(sameColumn.isAllowed, isFalse);
      expect(sameColumn.ignored, isTrue);
    });

    test('does not offer Closed as a drag target', () {
      for (final status in [
        TaskStatus.created,
        TaskStatus.started,
        TaskStatus.inProgress,
        TaskStatus.completed,
        TaskStatus.closed,
      ]) {
        final result = KanbanBoard.evaluateMove(
          task: _task('a', status),
          target: TaskStatus.closed,
        );
        expect(result.isAllowed, isFalse, reason: status.name);
      }
    });

    test('reopens legacy Closed tasks the same way as Completed', () {
      final fromClosed = KanbanBoard.evaluateMove(
        task: _task('a', TaskStatus.closed),
        target: TaskStatus.started,
      );
      expect(fromClosed.isAllowed, isTrue);

      final fromCompleted = KanbanBoard.evaluateMove(
        task: _task('a', TaskStatus.completed),
        target: TaskStatus.started,
      );
      expect(fromCompleted.isAllowed, isTrue);
    });

    test('dropping onto Completed from same display column is ignored', () {
      final result = KanbanBoard.evaluateMove(
        task: _task('a', TaskStatus.closed),
        target: TaskStatus.completed,
      );
      expect(result.ignored, isTrue);
    });
  });
}

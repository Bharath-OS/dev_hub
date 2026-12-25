import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/workspace/domain/workspace_task_progress.dart';
import 'package:flutter_test/flutter_test.dart';

TasksEntity _task(TaskStatus status, {String id = '1'}) {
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
  group('WorkspaceTaskProgressCalculator', () {
    test('returns empty progress when there are no tasks', () {
      final result = WorkspaceTaskProgressCalculator.fromTasks(const []);

      expect(result.hasTasks, isFalse);
      expect(result.ratio, 0);
      expect(result.doneCount, 0);
      expect(result.totalCount, 0);
      expect(result.summaryLabel, 'No tasks yet');
      expect(result.percentDisplay, 0);
    });

    test('computes done/total ratio without in-review weight', () {
      final tasks = [
        _task(TaskStatus.completed, id: 'a'),
        _task(TaskStatus.completed, id: 'b'),
        _task(TaskStatus.created, id: 'c'),
        _task(TaskStatus.inProgress, id: 'd'),
      ];

      final result = WorkspaceTaskProgressCalculator.fromTasks(
        tasks,
        inReviewWeight: 0,
      );

      expect(result.hasTasks, isTrue);
      expect(result.doneCount, 2);
      expect(result.totalCount, 4);
      expect(result.ratio, 0.5);
      expect(result.percentDisplay, 50);
      expect(result.summaryLabel, '2 of 4 tasks done');
    });

    test('applies half credit for started and in-progress tasks by default', () {
      final tasks = [
        _task(TaskStatus.completed, id: 'a'),
        _task(TaskStatus.started, id: 'b'),
        _task(TaskStatus.created, id: 'c'),
      ];

      final result = WorkspaceTaskProgressCalculator.fromTasks(tasks);

      // (1 + 0.5 * 1) / 3
      expect(result.inReviewCount, 1);
      expect(result.ratio, closeTo(0.5, 0.001));
      expect(result.percentDisplay, 50);
    });

    test('clamps ratio to 1.0', () {
      final tasks = List.generate(
        3,
        (i) => _task(TaskStatus.completed, id: '$i'),
      );

      final result = WorkspaceTaskProgressCalculator.fromTasks(tasks);
      expect(result.ratio, 1);
      expect(result.percentDisplay, 100);
    });
  });
}
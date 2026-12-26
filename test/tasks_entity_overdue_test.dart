import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:flutter_test/flutter_test.dart';

TasksEntity _task({TaskStatus status = TaskStatus.created, DateTime? dueDate}) {
  return TasksEntity(
    id: '1',
    title: 't',
    description: '',
    assignees: const [],
    priority: TaskPriority.medium,
    workspaceId: 'ws',
    teamId: 1,
    createdAt: DateTime.utc(2026, 1, 1),
    status: status,
    dueDate: dueDate,
  );
}

void main() {
  group('TasksEntity.isOverdue', () {
    test('is false when due today for an open task', () {
      final today = DateTime.now();
      expect(_task(dueDate: today).isOverdue, isFalse);
    });

    test('is true when due before today and not finished', () {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      expect(_task(dueDate: yesterday).isOverdue, isTrue);
    });

    test('is false when completed even if due date passed', () {
      final yesterday = DateTime.now().subtract(const Duration(days: 3));
      expect(
        _task(status: TaskStatus.completed, dueDate: yesterday).isOverdue,
        isFalse,
      );
    });
  });
}

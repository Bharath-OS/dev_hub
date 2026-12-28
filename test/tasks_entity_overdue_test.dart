import 'package:dev_hub/core/utils/calendar_date.dart';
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
    final today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );
    final yesterday = today.subtract(const Duration(days: 1));

    test('is false when due today for an open task', () {
      expect(_task(dueDate: today).isOverdue, isFalse);
    });

    test('is true when due before today and not finished', () {
      expect(_task(dueDate: yesterday).isOverdue, isTrue);
    });

    test('is false when completed even if due date passed', () {
      expect(
        _task(status: TaskStatus.completed, dueDate: yesterday).isOverdue,
        isFalse,
      );
    });

    test('is false when legacy Closed even if due date passed', () {
      expect(
        _task(status: TaskStatus.closed, dueDate: yesterday).isOverdue,
        isFalse,
      );
    });

    test('In Progress due yesterday is overdue', () {
      expect(
        _task(status: TaskStatus.inProgress, dueDate: yesterday).isOverdue,
        isTrue,
      );
    });

    test('compares UTC-stored due dates on the local calendar day', () {
      final localYesterday = yesterday;
      final asUtc = DateTime.utc(
        localYesterday.year,
        localYesterday.month,
        localYesterday.day,
      );
      expect(_task(dueDate: asUtc).isOverdue, isTrue);
    });

    test('IST after midnight: due Dec 27 viewed Dec 28 01:15 is overdue', () {
      final due = CalendarDate.tryParse('2026-12-27')!;
      final viewed = DateTime(2026, 12, 28, 1, 15);
      expect(
        _task(status: TaskStatus.inProgress, dueDate: due).isOverdueAt(viewed),
        isTrue,
      );
    });

    test('UTC midnight for Dec 27 is still overdue on Dec 28 local', () {
      final dueUtc = DateTime.utc(2026, 12, 27);
      final viewed = DateTime(2026, 12, 28, 1, 15);
      expect(_task(dueDate: dueUtc).isOverdueAt(viewed), isTrue);
    });

    test('due today at 01:15 local is not overdue', () {
      final due = DateTime(2026, 12, 28);
      final viewed = DateTime(2026, 12, 28, 1, 15);
      expect(_task(dueDate: due).isOverdueAt(viewed), isFalse);
    });
  });
}

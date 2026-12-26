import 'package:dev_hub/features/milestone/domain/entity/milestone_entity.dart';
import 'package:flutter_test/flutter_test.dart';

MilestoneEntity _milestone({
  int open = 0,
  int closed = 0,
  DateTime? dueDate,
  String state = 'open',
}) {
  return MilestoneEntity(
    id: 'ms-1',
    workspaceId: 'ws',
    title: 'Release',
    description: '',
    state: state,
    openIssueCount: open,
    closedIssueCount: closed,
    owner: 'o',
    repo: 'r',
    createdBy: 'u',
    createdAt: DateTime.utc(2026, 1, 1),
    updatedAt: DateTime.utc(2026, 1, 1),
    dueDate: dueDate,
  );
}

void main() {
  group('MilestoneEntity progress', () {
    test('returns zero when there are no linked issues', () {
      expect(_milestone().progress, 0);
      expect(_milestone(open: 0, closed: 0).totalIssueCount, 0);
    });

    test('returns one when every linked issue is closed', () {
      expect(_milestone(open: 0, closed: 3).progress, 1);
    });

    test('returns ratio without division errors', () {
      expect(_milestone(open: 2, closed: 2).progress, 0.5);
    });
  });

  group('MilestoneEntity overdue', () {
    test('is overdue when open and due date is before today', () {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      expect(_milestone(dueDate: yesterday).isOverdue, isTrue);
    });

    test('is not overdue on due date or when closed', () {
      final today = DateTime.now();
      expect(_milestone(dueDate: today).isOverdue, isFalse);
      final yesterday = DateTime.now().subtract(const Duration(days: 2));
      expect(
        _milestone(dueDate: yesterday, state: 'closed').isOverdue,
        isFalse,
      );
    });
  });
}

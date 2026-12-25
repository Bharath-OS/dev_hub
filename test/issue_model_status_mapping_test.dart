import 'package:dev_hub/features/task_management/data/models/issue_model.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('IssueModel status regression', () {
    IssueModel model(String state) => IssueModel(
          issueId: '1',
          title: 't',
          description: 'd',
          workspaceId: 'ws',
          teamId: '1',
          createdAt: '2026-01-01T00:00:00Z',
          updatedAt: '2026-01-01T00:00:00Z',
          state: state,
        );

    test('maps workflow state strings to TaskStatus', () {
      expect(model('open').toEntity().status, TaskStatus.created);
      expect(model('in_progress').toEntity().status, TaskStatus.inProgress);
      expect(model('in_review').toEntity().status, TaskStatus.inProgress);
      expect(model('completed').toEntity().status, TaskStatus.completed);
      expect(model('closed').toEntity().status, TaskStatus.closed);
    });

    test('fromFirestore reads legacy state field', () {
      final fromFs = IssueModel.fromFirestore({
        'issueId': '9',
        'title': 'Legacy',
        'workspace_id': 'ws',
        'team_id': '2',
        'created_at': '2026-01-01',
        'updated_at': '2026-01-01',
        'state': 'in_review',
      });
      expect(fromFs.toEntity().status, TaskStatus.inProgress);
    });
  });
}
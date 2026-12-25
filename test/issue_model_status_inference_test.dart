import 'package:dev_hub/features/task_management/data/models/issue_model.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('open state with linked open PR maps to in progress', () {
    final model = IssueModel.fromFirestore({
      'issueId': '15',
      'title': 'Fix readme',
      'description': '',
      'workspace_id': 'ws',
      'team_id': '1',
      'state': 'open',
      'created_at': DateTime(2024).toIso8601String(),
      'updated_at': DateTime(2024).toIso8601String(),
      'linked_pr': {
        'number': 99,
        'html_url': 'https://github.com/o/r/pull/99',
        'title': 'PR',
        'state': 'open',
        'merged': false,
        'author_login': 'dev',
      },
    });

    expect(model.toEntity().status, TaskStatus.inProgress);
  });
}
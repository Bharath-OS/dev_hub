import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:flutter_test/flutter_test.dart';

/// Mirrors the delete dialog copy branching used by task detail / list screens.
String deleteTaskDialogDescription(TasksEntity task) {
  if (task.hasGitHubIssue) {
    return 'This will close the GitHub issue as not planned and remove it from DevHub. Continue?';
  }
  return 'This will permanently remove the task from DevHub. Continue?';
}

TasksEntity _task({int? githubIssueNumber, String? htmlUrl, String id = 'a'}) {
  return TasksEntity(
    id: id,
    title: 't',
    description: '',
    assignees: const [],
    priority: TaskPriority.medium,
    workspaceId: 'ws',
    teamId: 1,
    createdAt: DateTime.utc(2026, 1, 1),
    githubIssueNumber: githubIssueNumber,
    htmlUrl: htmlUrl,
  );
}

void main() {
  test('DevHub-only wording when no GitHub issue is linked', () {
    final task = _task();
    expect(task.hasGitHubIssue, isFalse);
    expect(
      deleteTaskDialogDescription(task),
      'This will permanently remove the task from DevHub. Continue?',
    );
  });

  test('GitHub wording when issue number is present', () {
    final task = _task(githubIssueNumber: 12);
    expect(task.hasGitHubIssue, isTrue);
    expect(
      deleteTaskDialogDescription(task),
      contains('close the GitHub issue as not planned'),
    );
  });
}

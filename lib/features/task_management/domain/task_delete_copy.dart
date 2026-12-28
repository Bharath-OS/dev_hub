import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';

/// Shared delete-dialog copy for task detail and task list screens.
String taskDeleteDialogDescription(TasksEntity task) {
  if (task.hasGitHubIssue) {
    return 'This will close the GitHub issue as not planned and remove it from DevHub. Continue?';
  }
  return 'This will permanently remove the task from DevHub. Continue?';
}

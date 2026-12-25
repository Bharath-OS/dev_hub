import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('teamChatStatusMessage phrases manual transitions', () {
    expect(
      TaskStatusWorkflow.teamChatStatusMessage(
        actorName: 'Ada',
        taskTitle: 'Fix readme',
        from: TaskStatus.created,
        to: TaskStatus.started,
      ),
      'Ada started Fix readme',
    );
    expect(
      TaskStatusWorkflow.teamChatStatusMessage(
        actorName: 'Ada',
        taskTitle: 'Fix readme',
        from: TaskStatus.started,
        to: TaskStatus.inProgress,
      ),
      'Ada marked Fix readme in progress',
    );
  });
}

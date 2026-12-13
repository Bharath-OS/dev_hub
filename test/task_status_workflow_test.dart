import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TaskStatusWorkflow', () {
    test('maps TaskStatus to existing Firestore state strings', () {
      expect(
        TaskStatusWorkflow.firestoreStateFor(TaskStatus.todo),
        'open',
      );
      expect(
        TaskStatusWorkflow.firestoreStateFor(TaskStatus.inProgress),
        'in_progress',
      );
      expect(
        TaskStatusWorkflow.firestoreStateFor(TaskStatus.inReview),
        'in_review',
      );
      expect(
        TaskStatusWorkflow.firestoreStateFor(TaskStatus.done),
        'closed',
      );
    });

    test('parses Firestore state strings into TaskStatus', () {
      expect(TaskStatusWorkflow.fromFirestoreState('open'), TaskStatus.todo);
      expect(
        TaskStatusWorkflow.fromFirestoreState('in_progress'),
        TaskStatus.inProgress,
      );
      expect(
        TaskStatusWorkflow.fromFirestoreState('in_review'),
        TaskStatus.inReview,
      );
      expect(TaskStatusWorkflow.fromFirestoreState('closed'), TaskStatus.done);
    });

    test('allows forward workflow and reopen transitions', () {
      expect(
        TaskStatusWorkflow.canTransition(
          TaskStatus.todo,
          TaskStatus.inProgress,
        ),
        isTrue,
      );
      expect(
        TaskStatusWorkflow.canTransition(
          TaskStatus.inProgress,
          TaskStatus.inReview,
        ),
        isTrue,
      );
      expect(
        TaskStatusWorkflow.canTransition(
          TaskStatus.inProgress,
          TaskStatus.done,
        ),
        isTrue,
      );
      expect(
        TaskStatusWorkflow.canTransition(
          TaskStatus.inReview,
          TaskStatus.done,
        ),
        isTrue,
      );
      expect(
        TaskStatusWorkflow.canTransition(
          TaskStatus.inReview,
          TaskStatus.inProgress,
        ),
        isTrue,
      );
      expect(
        TaskStatusWorkflow.canTransition(
          TaskStatus.done,
          TaskStatus.inProgress,
        ),
        isTrue,
      );
    });

    test('blocks invalid transitions', () {
      expect(
        TaskStatusWorkflow.canTransition(TaskStatus.todo, TaskStatus.done),
        isFalse,
      );
      expect(
        TaskStatusWorkflow.canTransition(
          TaskStatus.todo,
          TaskStatus.inReview,
        ),
        isFalse,
      );
      expect(
        TaskStatusWorkflow.canTransition(
          TaskStatus.done,
          TaskStatus.inReview,
        ),
        isFalse,
      );
      expect(
        TaskStatusWorkflow.canTransition(
          TaskStatus.inProgress,
          TaskStatus.inProgress,
        ),
        isFalse,
      );
    });

    test('shouldSyncStatusToGitHub only for close and reopen', () {
      expect(
        TaskStatusWorkflow.shouldSyncStatusToGitHub(
          previousFirestoreState: 'open',
          newFirestoreState: 'in_progress',
        ),
        isFalse,
      );
      expect(
        TaskStatusWorkflow.shouldSyncStatusToGitHub(
          previousFirestoreState: 'in_review',
          newFirestoreState: 'closed',
        ),
        isTrue,
      );
      expect(
        TaskStatusWorkflow.shouldSyncStatusToGitHub(
          previousFirestoreState: 'closed',
          newFirestoreState: 'open',
        ),
        isTrue,
      );
      expect(
        TaskStatusWorkflow.shouldSyncStatusToGitHub(
          previousFirestoreState: 'closed',
          newFirestoreState: 'in_progress',
        ),
        isTrue,
      );
    });

    test('buildUpdateParams keeps mark-complete GitHub shape', () {
      final task = TasksEntity(
        id: '42',
        title: 'Fix bug',
        description: '',
        assignees: const [],
        priority: TaskPriority.medium,
        workspaceId: 'ws',
        teamId: 1,
        createdAt: DateTime(2026, 1, 1),
        status: TaskStatus.inReview,
      );
      final params = TaskStatusWorkflow.buildUpdateParams(
        task: task,
        targetStatus: TaskStatus.done,
        owner: 'org',
        repo: 'repo',
        workspaceId: 'ws',
        teamId: '1',
        actorLogin: 'dev',
      );
      expect(params.state, 'closed');
      expect(params.stateReason, 'completed');
    });
  });
}
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TaskStatusWorkflow', () {
    test('maps TaskStatus to Firestore state strings', () {
      expect(
        TaskStatusWorkflow.firestoreStateFor(TaskStatus.created),
        'created',
      );
      expect(
        TaskStatusWorkflow.firestoreStateFor(TaskStatus.started),
        'started',
      );
      expect(
        TaskStatusWorkflow.firestoreStateFor(TaskStatus.inProgress),
        'in_progress',
      );
      expect(
        TaskStatusWorkflow.firestoreStateFor(TaskStatus.completed),
        'completed',
      );
      expect(TaskStatusWorkflow.firestoreStateFor(TaskStatus.closed), 'closed');
    });

    test('parses current and legacy Firestore state strings', () {
      expect(TaskStatusWorkflow.fromFirestoreState('open'), TaskStatus.created);
      expect(
        TaskStatusWorkflow.fromFirestoreState('created'),
        TaskStatus.created,
      );
      expect(
        TaskStatusWorkflow.fromFirestoreState('started'),
        TaskStatus.started,
      );
      expect(
        TaskStatusWorkflow.fromFirestoreState('in_progress'),
        TaskStatus.inProgress,
      );
      expect(
        TaskStatusWorkflow.fromFirestoreState('in_review'),
        TaskStatus.inProgress,
      );
      expect(
        TaskStatusWorkflow.fromFirestoreState('completed'),
        TaskStatus.completed,
      );
      expect(
        TaskStatusWorkflow.fromFirestoreState('closed'),
        TaskStatus.closed,
      );
    });

    test('allows the manual lifecycle and reopen transitions', () {
      expect(
        TaskStatusWorkflow.canTransition(
          TaskStatus.created,
          TaskStatus.started,
        ),
        isTrue,
      );
      expect(
        TaskStatusWorkflow.canTransition(
          TaskStatus.created,
          TaskStatus.inProgress,
        ),
        isTrue,
      );
      expect(
        TaskStatusWorkflow.canTransition(
          TaskStatus.started,
          TaskStatus.completed,
        ),
        isTrue,
      );
      expect(
        TaskStatusWorkflow.canTransition(
          TaskStatus.inProgress,
          TaskStatus.completed,
        ),
        isTrue,
      );
      expect(
        TaskStatusWorkflow.canTransition(
          TaskStatus.completed,
          TaskStatus.started,
        ),
        isTrue,
      );
      expect(
        TaskStatusWorkflow.canTransition(TaskStatus.closed, TaskStatus.started),
        isTrue,
      );
    });

    test('UI labels treat legacy Closed as Completed', () {
      expect(TaskStatusWorkflow.label(TaskStatus.closed), 'Completed');
      expect(TaskStatusWorkflow.label(TaskStatus.completed), 'Completed');
    });

    test('blocks manual completion while the linked pull request is open', () {
      TasksEntity task({TaskLinkedPr? pr}) => TasksEntity(
        id: '7',
        title: 'Work',
        description: '',
        assignees: const [],
        priority: TaskPriority.medium,
        workspaceId: 'ws',
        teamId: 1,
        createdAt: DateTime(2026),
        status: TaskStatus.inProgress,
        linkedPr: pr,
      );
      const open = TaskLinkedPr(
        number: 4,
        htmlUrl: 'https://github.com/acme/app/pull/4',
        title: 'Fix',
        state: 'open',
        merged: false,
        authorLogin: 'sam',
      );
      const closed = TaskLinkedPr(
        number: 4,
        htmlUrl: 'https://github.com/acme/app/pull/4',
        title: 'Fix',
        state: 'closed',
        merged: false,
        authorLogin: 'sam',
      );
      const merged = TaskLinkedPr(
        number: 4,
        htmlUrl: 'https://github.com/acme/app/pull/4',
        title: 'Fix',
        state: 'closed',
        merged: true,
        authorLogin: 'sam',
      );

      expect(
        TaskStatusWorkflow.completionBlockedByOpenPullRequest(task(pr: open)),
        isTrue,
      );
      expect(
        TaskStatusWorkflow.completionBlockedByOpenPullRequest(task(pr: closed)),
        isFalse,
      );
      expect(
        TaskStatusWorkflow.completionBlockedByOpenPullRequest(task(pr: merged)),
        isFalse,
      );
      expect(
        TaskStatusWorkflow.completionBlockedByOpenPullRequest(task()),
        isFalse,
      );
    });

    test('blocks invalid transitions', () {
      expect(
        TaskStatusWorkflow.canTransition(
          TaskStatus.created,
          TaskStatus.completed,
        ),
        isFalse,
      );
      expect(
        TaskStatusWorkflow.canTransition(
          TaskStatus.completed,
          TaskStatus.closed,
        ),
        isFalse,
      );
      expect(
        TaskStatusWorkflow.canTransition(
          TaskStatus.closed,
          TaskStatus.inProgress,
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

    test('shouldSyncStatusToGitHub only for finish and reopen', () {
      expect(
        TaskStatusWorkflow.shouldSyncStatusToGitHub(
          previousFirestoreState: 'created',
          newFirestoreState: 'started',
        ),
        isFalse,
      );
      expect(
        TaskStatusWorkflow.shouldSyncStatusToGitHub(
          previousFirestoreState: 'in_progress',
          newFirestoreState: 'completed',
        ),
        isTrue,
      );
      expect(
        TaskStatusWorkflow.shouldSyncStatusToGitHub(
          previousFirestoreState: 'completed',
          newFirestoreState: 'started',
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

    test('GitHub issue body maps completed and closed to closed', () {
      expect(TaskStatusWorkflow.githubIssueStateFor('completed'), 'closed');
      expect(TaskStatusWorkflow.githubIssueStateFor('closed'), 'closed');
      expect(TaskStatusWorkflow.githubIssueStateFor('started'), 'open');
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
        status: TaskStatus.inProgress,
        githubIssueNumber: 42,
      );
      final params = TaskStatusWorkflow.buildUpdateParams(
        task: task,
        targetStatus: TaskStatus.completed,
        owner: 'org',
        repo: 'repo',
        workspaceId: 'ws',
        teamId: '1',
        actorLogin: 'dev',
      );
      expect(params.state, 'completed');
      expect(params.stateReason, 'completed');
      expect(params.toGitHubBody()['state'], 'closed');
    });
  });
}

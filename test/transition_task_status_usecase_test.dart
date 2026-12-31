import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/task_management/data/models/issue_model.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/repository/issue_repository.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';
import 'package:dev_hub/features/task_management/domain/usecases/transition_task_status_usecase.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

class _FakeIssueRepository implements IssueRepository {
  UpdateIssueParams? lastUpdate;

  @override
  Future<Either<Failure, IssueModel>> updateIssue(
    UpdateIssueParams params,
  ) async {
    lastUpdate = params;
    return right(
      IssueModel(
        issueId: params.issueId,
        title: 't',
        description: '',
        workspaceId: params.workspaceId,
        teamId: params.teamId,
        createdAt: '2026-01-01',
        updatedAt: '2026-01-01',
        state: params.state ?? 'open',
      ),
    );
  }

  @override
  Future<Either<Failure, IssueModel>> createIssue(CreateIssueParams params) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, void>> deleteIssue(DeleteIssueParams params) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, IssueModel>> getIssue(GetIssueParams params) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, List<IssueModel>>> getAllIssues(
    GetAllIssuesParams params,
  ) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, List<IssueModel>>> getAssignedIssues(
    GetAssignedIssuesParams params,
  ) =>
      throw UnimplementedError();
}

void main() {
  group('TransitionTaskStatusUseCase', () {
    late _FakeIssueRepository repo;
    late TransitionTaskStatusUseCase useCase;

    final task = TasksEntity(
      id: '7',
      title: 'Work',
      description: '',
      assignees: const [],
      priority: TaskPriority.medium,
      workspaceId: 'ws',
      teamId: 1,
      createdAt: DateTime(2026),
      status: TaskStatus.created,
    );

    setUp(() {
      repo = _FakeIssueRepository();
      useCase = TransitionTaskStatusUseCase(repo);
    });

    test('rejects invalid transitions in domain layer', () async {
      final result = await useCase(
        TransitionTaskStatusParams(
          task: task,
          targetStatus: TaskStatus.completed,
          owner: 'o',
          repo: 'r',
          workspaceId: 'ws',
          teamId: '1',
        ),
      );
      expect(result.isLeft(), isTrue);
      expect(repo.lastUpdate, isNull);
    });

    test('rejects completion while the linked pull request is open', () async {
      final openPrTask = TasksEntity(
        id: '7',
        title: 'Work',
        description: '',
        assignees: const [],
        priority: TaskPriority.medium,
        workspaceId: 'ws',
        teamId: 1,
        createdAt: DateTime(2026),
        status: TaskStatus.inProgress,
        linkedPr: const TaskLinkedPr(
          number: 4,
          htmlUrl: 'https://github.com/acme/app/pull/4',
          title: 'Fix',
          state: 'open',
          merged: false,
          authorLogin: 'sam',
        ),
      );
      final result = await useCase(
        TransitionTaskStatusParams(
          task: openPrTask,
          targetStatus: TaskStatus.completed,
          owner: 'o',
          repo: 'r',
          workspaceId: 'ws',
          teamId: '1',
        ),
      );
      expect(result.isLeft(), isTrue);
      result.fold(
        (failure) => expect(
          failure.message,
          TaskStatusWorkflow.openPullRequestCompletionNote,
        ),
        (_) => fail('expected rejection'),
      );
      expect(repo.lastUpdate, isNull);
    });

    test('delegates valid transition to repository.updateIssue', () async {
      final result = await useCase(
        TransitionTaskStatusParams(
          task: task,
          targetStatus: TaskStatus.started,
          owner: 'o',
          repo: 'r',
          workspaceId: 'ws',
          teamId: '1',
        ),
      );
      expect(result.isRight(), isTrue);
      expect(repo.lastUpdate?.state, 'started');
    });
  });
}
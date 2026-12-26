import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/task_management/data/models/issue_model.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/repository/issue_repository.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:fpdart/fpdart.dart';

/// In-memory [IssueRepository] for integration tests (no Firebase/GitHub).
class FakeIssueRepository implements IssueRepository {
  FakeIssueRepository([List<IssueModel>? seed]) {
    for (final issue in seed ?? const []) {
      _issues[issue.issueId] = issue;
    }
  }

  final Map<String, IssueModel> _issues = {};
  UpdateIssueParams? lastUpdate;

  void seedIssue(IssueModel issue) => _issues[issue.issueId] = issue;

  @override
  Future<Either<Failure, IssueModel>> updateIssue(
    UpdateIssueParams params,
  ) async {
    lastUpdate = params;
    final existing = _issues[params.issueId];
    final updated = IssueModel(
      issueId: params.issueId,
      title: params.title ?? existing?.title ?? 'task',
      description: params.description ?? existing?.description ?? '',
      workspaceId: params.workspaceId,
      teamId: params.teamId,
      createdAt: existing?.createdAt ?? '2026-01-01',
      updatedAt: '2026-01-02',
      state: params.state ?? existing?.state ?? 'open',
      owner: params.owner,
      repo: params.repo,
    );
    _issues[params.issueId] = updated;
    return right(updated);
  }

  @override
  Future<Either<Failure, IssueModel>> createIssue(
    CreateIssueParams params,
  ) async {
    final id = 'issue-${_issues.length + 1}';
    final now = DateTime.now().toUtc().toIso8601String();
    final issue = IssueModel(
      issueId: id,
      title: params.title,
      description: params.description,
      workspaceId: params.workspaceId,
      teamId: params.teamId,
      createdAt: now,
      updatedAt: now,
      state: params.state,
      assignees: params.assignees,
      owner: params.owner,
      repo: params.repo,
      milestone: params.milestone,
      milestoneId: params.milestoneId,
      priority: params.priority,
      dueDate: params.dueDate,
    );
    _issues[id] = issue;
    return right(issue);
  }

  @override
  Future<Either<Failure, void>> deleteIssue(DeleteIssueParams params) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, IssueModel>> getIssue(GetIssueParams params) async {
    final issue = _issues[params.issueId];
    if (issue == null) {
      return left(Failure('not found'));
    }
    return right(issue);
  }

  @override
  Future<Either<Failure, List<IssueModel>>> getAllIssues(
    GetAllIssuesParams params,
  ) async {
    final list = _issues.values
        .where(
          (i) =>
              i.workspaceId == params.workspaceId && i.teamId == params.teamId,
        )
        .toList();
    return right(list);
  }

  @override
  Future<Either<Failure, List<IssueModel>>> getAssignedIssues(
    GetAssignedIssuesParams params,
  ) => throw UnimplementedError();

  static IssueModel fromTask(
    TasksEntity task, {
    String owner = 'o',
    String repo = 'r',
  }) {
    return IssueModel(
      issueId: task.id,
      title: task.title,
      description: task.description,
      workspaceId: task.workspaceId,
      teamId: task.teamId.toString(),
      createdAt: task.createdAt.toIso8601String(),
      updatedAt: task.createdAt.toIso8601String(),
      state: TaskStatusWorkflow.firestoreStateFor(task.status),
      owner: owner,
      repo: repo,
    );
  }
}

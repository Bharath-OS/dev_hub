import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/usecases/usecase.dart';
import 'package:dev_hub/features/task_management/data/models/issue_model.dart';
import 'package:dev_hub/features/task_management/domain/repository/issue_repository.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:fpdart/fpdart.dart';

/// Applies a validated workflow transition (presentation → domain → data).
class TransitionTaskStatusUseCase
    implements UseCase<IssueModel, TransitionTaskStatusParams> {
  final IssueRepository repository;

  TransitionTaskStatusUseCase(this.repository);

  @override
  Future<Either<Failure, IssueModel>> call(
    TransitionTaskStatusParams params,
  ) async {
    if (!TaskStatusWorkflow.canTransition(
      params.currentStatus,
      params.targetStatus,
    )) {
      return left(
        Failure(
          'Cannot move from ${params.currentStatus.name} to ${params.targetStatus.name}',
        ),
      );
    }

    if (TaskStatusWorkflow.isFinished(params.targetStatus) &&
        TaskStatusWorkflow.completionBlockedByOpenPullRequest(params.task)) {
      return left(
        ValidationFailure(TaskStatusWorkflow.openPullRequestCompletionNote),
      );
    }

    final update = TaskStatusWorkflow.buildUpdateParams(
      task: params.task,
      targetStatus: params.targetStatus,
      owner: params.owner,
      repo: params.repo,
      workspaceId: params.workspaceId,
      teamId: params.teamId,
      actorLogin: params.actorLogin,
      actorUid: params.actorUid,
    );

    return repository.updateIssue(update);
  }
}
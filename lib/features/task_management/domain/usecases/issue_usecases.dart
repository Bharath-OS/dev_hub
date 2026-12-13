import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/usecases/usecase.dart';
import 'package:dev_hub/features/task_management/data/models/issue_model.dart';
import 'package:dev_hub/features/task_management/domain/repository/issue_repository.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:fpdart/fpdart.dart';

class CreateIssueUseCase implements UseCase<IssueModel, CreateIssueParams> {
  final IssueRepository repository;

  CreateIssueUseCase(this.repository);

  @override
  Future<Either<Failure, IssueModel>> call(CreateIssueParams params) {
    return repository.createIssue(params);
  }
}

class UpdateIssueUseCase implements UseCase<IssueModel, UpdateIssueParams> {
  final IssueRepository repository;

  UpdateIssueUseCase(this.repository);

  @override
  Future<Either<Failure, IssueModel>> call(UpdateIssueParams params) {
    return repository.updateIssue(params);
  }
}

class DeleteIssueUseCase implements UseCase<void, DeleteIssueParams> {
  final IssueRepository repository;

  DeleteIssueUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(DeleteIssueParams params) {
    return repository.deleteIssue(params);
  }
}

class GetIssueUseCase implements UseCase<IssueModel, GetIssueParams> {
  final IssueRepository repository;

  GetIssueUseCase(this.repository);

  @override
  Future<Either<Failure, IssueModel>> call(GetIssueParams params) {
    return repository.getIssue(params);
  }
}

class GetAllIssuesUseCase
    implements UseCase<List<IssueModel>, GetAllIssuesParams> {
  final IssueRepository repository;

  GetAllIssuesUseCase(this.repository);

  @override
  Future<Either<Failure, List<IssueModel>>> call(GetAllIssuesParams params) {
    return repository.getAllIssues(params);
  }
}

class GetAssignedIssuesUseCase
    implements UseCase<List<IssueModel>, GetAssignedIssuesParams> {
  final IssueRepository repository;

  GetAssignedIssuesUseCase(this.repository);

  @override
  Future<Either<Failure, List<IssueModel>>> call(
    GetAssignedIssuesParams params,
  ) {
    return repository.getAssignedIssues(params);
  }
}

import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/task_management/data/models/issue_model.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:fpdart/fpdart.dart';

abstract class IssueRepository {
  Future<Either<Failure, IssueModel>> createIssue(CreateIssueParams params);

  Future<Either<Failure, IssueModel>> updateIssue(UpdateIssueParams params);

  /// Closes the issue on GitHub (issues cannot be deleted via API),
  /// then removes the Firestore document.
  Future<Either<Failure, void>> deleteIssue(DeleteIssueParams params);

  Future<Either<Failure, IssueModel>> getIssue(GetIssueParams params);

  Future<Either<Failure, List<IssueModel>>> getAllIssues(
    GetAllIssuesParams params,
  );

  Future<Either<Failure, List<IssueModel>>> getAssignedIssues(
    GetAssignedIssuesParams params,
  );
}

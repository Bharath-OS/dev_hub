import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/utils/api_response_validator.dart';
import 'package:dev_hub/features/task_management/data/datasource/issue_github_datasource.dart';
import 'package:dev_hub/features/task_management/data/datasource/issue_remote_datasource.dart';
import 'package:dev_hub/features/task_management/data/models/issue_model.dart';
import 'package:dev_hub/features/task_management/domain/repository/issue_repository.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:fpdart/fpdart.dart';

class IssueRepositoryImpl implements IssueRepository {
  final IssueRemoteDatasource issueRemoteDatasource;
  final IssueGithubDatasource issueGithubDatasource;

  IssueRepositoryImpl({
    required this.issueRemoteDatasource,
    required this.issueGithubDatasource,
  });

  @override
  Future<Either<Failure, IssueModel>> createIssue(
    CreateIssueParams params,
  ) async {
    try {
      final response = await issueGithubDatasource.createIssue(params);
      final validated = ApiResponseValidator.validate(response);
      return await validated.fold(
        (failure) async => left(failure),
        (apiResponse) async {
          final data = apiResponse.data as Map<String, dynamic>;
          final issue = IssueModel.fromGitHub(
            json: data,
            workspaceId: params.workspaceId,
            teamId: params.teamId,
            milestone: params.milestone,
            priority: params.priority,
          );
          final saved = await issueRemoteDatasource.createIssue(
            workspaceId: params.workspaceId,
            teamId: params.teamId,
            issue: issue,
          );
          return right(saved);
        },
      );
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, IssueModel>> updateIssue(
    UpdateIssueParams params,
  ) async {
    try {
      final response = await issueGithubDatasource.updateIssue(params);
      final validated = ApiResponseValidator.validate(response);
      return await validated.fold(
        (failure) async => left(failure),
        (apiResponse) async {
          final data = apiResponse.data as Map<String, dynamic>;
          final firestoreData = <String, dynamic>{
            if (params.title != null) 'title': params.title,
            if (params.description != null) 'description': params.description,
            if (params.assignees != null) ...{
              'assignee':
                  params.assignees!.isNotEmpty ? params.assignees!.first : '',
              'assignees': params.assignees,
            },
            if (params.milestone != null) 'milestone': params.milestone,
            if (params.priority != null) 'priority': params.priority,
            if (params.state != null) 'state': params.state,
            'html_url': data['html_url'],
            'updated_at':
                data['updated_at'] ?? DateTime.now().toIso8601String(),
          };
          final updated = await issueRemoteDatasource.updateIssue(
            workspaceId: params.workspaceId,
            teamId: params.teamId,
            issueId: params.issueId,
            data: firestoreData,
          );
          return right(updated);
        },
      );
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteIssue(DeleteIssueParams params) async {
    try {
      // GitHub cannot delete issues — close them, then drop Firestore doc.
      final closeResponse = await issueGithubDatasource.updateIssue(
        UpdateIssueParams(
          issueId: params.issueId,
          owner: params.owner,
          repo: params.repo,
          workspaceId: params.workspaceId,
          teamId: params.teamId,
          state: 'closed',
        ),
      );
      final validated = ApiResponseValidator.validate(closeResponse);
      return await validated.fold(
        (failure) async => left(failure),
        (_) async {
          await issueRemoteDatasource.deleteIssue(
            workspaceId: params.workspaceId,
            teamId: params.teamId,
            issueId: params.issueId,
          );
          return right(null);
        },
      );
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, IssueModel>> getIssue(GetIssueParams params) async {
    try {
      final issue = await issueRemoteDatasource.getIssue(
        workspaceId: params.workspaceId,
        teamId: params.teamId,
        issueId: params.issueId,
      );
      return right(issue);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, List<IssueModel>>> getAllIssues(
    GetAllIssuesParams params,
  ) async {
    try {
      final issues = await issueRemoteDatasource.getAllIssues(
        workspaceId: params.workspaceId,
        teamId: params.teamId,
      );
      return right(issues);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }
}

import 'package:dev_hub/core/constants/api_endpoints.dart';
import 'package:dev_hub/core/params/api_params.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:dev_hub/shared/data/datasources/remote/api_client.dart';
import 'package:dio/dio.dart';

/// GitHub REST API calls for repository issues.
abstract interface class IssueGithubDatasource {
  Future<Response<dynamic>> createIssue(CreateIssueParams params);

  Future<Response<dynamic>> updateIssue(UpdateIssueParams params);

  Future<Response<dynamic>> getIssue(GetIssueParams params);

  Future<Response<dynamic>> getAllIssues({
    required String owner,
    required String repo,
  });
}

class IssueGithubDatasourceImpl implements IssueGithubDatasource {
  final ApiClientInterface apiService;
  final ApiEndpoints endpoints;

  IssueGithubDatasourceImpl({
    required this.apiService,
    required this.endpoints,
  });

  @override
  Future<Response<dynamic>> createIssue(CreateIssueParams params) async {
    final apiParams = ApiParams(
      endpoint: endpoints.createIssueEndpoint(
        owner: params.owner,
        repo: params.repo,
      ),
      data: params.toGitHubBody(),
    );
    final result = await apiService.post(apiParams);
    return result.fold((failure) => throw failure, (response) => response);
  }

  @override
  Future<Response<dynamic>> updateIssue(UpdateIssueParams params) async {
    final apiParams = ApiParams(
      endpoint: endpoints.updateIssueEndpoint(
        owner: params.owner,
        repo: params.repo,
        issueNumber: params.issueId,
      ),
      data: params.toGitHubBody(),
    );
    final result = await apiService.patch(apiParams);
    return result.fold((failure) => throw failure, (response) => response);
  }

  @override
  Future<Response<dynamic>> getIssue(GetIssueParams params) async {
    final apiParams = ApiParams(
      endpoint: endpoints.getIssueEndpoint(
        owner: params.owner,
        repo: params.repo,
        issueNumber: params.issueId,
      ),
    );
    final result = await apiService.get(apiParams);
    return result.fold((failure) => throw failure, (response) => response);
  }

  @override
  Future<Response<dynamic>> getAllIssues({
    required String owner,
    required String repo,
  }) async {
    final apiParams = ApiParams(
      endpoint: endpoints.listIssuesEndpoint(owner: owner, repo: repo),
    );
    final result = await apiService.get(apiParams);
    return result.fold((failure) => throw failure, (response) => response);
  }
}

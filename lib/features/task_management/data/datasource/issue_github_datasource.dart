import 'package:cloud_functions/cloud_functions.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/github_app/data/datasource/github_app_callable_errors.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

typedef GitHubIssueCallable =
    Future<Map<String, dynamic>> Function(
      String name,
      Map<String, dynamic> data,
    );

/// GitHub issue writes through the workspace GitHub App installation.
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
  final GitHubIssueCallable _call;

  IssueGithubDatasourceImpl({
    GitHubIssueCallable? call,
    FirebaseFunctions? functions,
  }) : _call = call ?? _firebaseCaller(functions ?? FirebaseFunctions.instance);

  static GitHubIssueCallable _firebaseCaller(FirebaseFunctions functions) {
    return (name, data) async {
      try {
        final result = await functions.httpsCallable(name).call(data);
        final raw = result.data;
        if (raw is Map) {
          return Map<String, dynamic>.from(raw);
        }
        return <String, dynamic>{};
      } on FirebaseFunctionsException catch (error) {
        debugPrint(
          'Unmapped GitHub issue callable error (hidden from user): '
          '${error.code} ${error.message}',
        );
        throw Failure(mapGitHubAppCallableError(error));
      }
    };
  }

  Response<dynamic> _response(Map<String, dynamic> data, int statusCode) {
    return Response<dynamic>(
      data: data,
      statusCode: statusCode,
      requestOptions: RequestOptions(path: '/github-app'),
    );
  }

  @override
  Future<Response<dynamic>> createIssue(CreateIssueParams params) async {
    if (params.workspaceId.trim().isEmpty ||
        params.owner.trim().isEmpty ||
        params.repo.trim().isEmpty) {
      throw Failure(
        'Workspace and repository are required to create a GitHub issue.',
      );
    }
    final data = await _call('create_github_issue', {
      'workspaceId': params.workspaceId,
      'owner': params.owner,
      'repo': params.repo,
      'title': params.title,
      'body': params.description,
      'assignees': params.assignees,
    });
    return _response(data, 201);
  }

  @override
  Future<Response<dynamic>> updateIssue(UpdateIssueParams params) async {
    if (params.workspaceId.trim().isEmpty || params.issueId.trim().isEmpty) {
      throw Failure(
        'Workspace and issue are required to update a GitHub issue.',
      );
    }
    final body = params.toGitHubBody();
    final data = await _call('update_github_issue', {
      'workspaceId': params.workspaceId,
      'owner': params.owner,
      'repo': params.repo,
      'issueNumber': params.issueId,
      if (body['title'] != null) 'title': body['title'],
      if (body['body'] != null) 'body': body['body'],
      if (body['assignees'] != null) 'assignees': body['assignees'],
      if (body['state'] != null) 'state': body['state'],
      if (params.stateReason != null) 'stateReason': params.stateReason,
    });
    return _response(data, 200);
  }

  @override
  Future<Response<dynamic>> getIssue(GetIssueParams params) async {
    throw Failure(
      'Task details are stored in Dev Hub. Use Sync to refresh from GitHub.',
    );
  }

  @override
  Future<Response<dynamic>> getAllIssues({
    required String owner,
    required String repo,
  }) async {
    throw Failure(
      'Task lists are stored in Dev Hub. Use Sync to refresh from GitHub.',
    );
  }
}

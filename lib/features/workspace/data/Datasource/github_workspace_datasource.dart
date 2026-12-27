import 'package:cloud_functions/cloud_functions.dart';
import 'package:dev_hub/core/constants/api_endpoints.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/params/api_params.dart';
import 'package:dev_hub/features/auth/data/models/user_model.dart';
import 'package:dev_hub/shared/data/datasources/remote/api_client.dart';
import '../../../../core/utils/api_response_validator.dart';
import '../model/repository_model.dart';

typedef OrgRepositoryLister =
    Future<List<Map<String, dynamic>>> Function(String orgName);

abstract interface class GithubWorkspaceDataSource {
  Future<List<RepositoryModel>> getRepositories({
    required String orgName,
    required String accessToken,
  });

  Future<List<UserModel>> searchMember({
    required String username,
    required String accessToken,
  });

  Future<List<UserModel>> getRepoCollaborators(String ownerNameWithRepoName);

  /// Returns the authenticated user (`GET /user`) so callers can tell who the
  /// workspace creator is. Returns null when no user can be resolved.
  Future<UserModel?> getAuthenticatedUser();

  Future<void> revokeRepoAccess(
    String repositoryName,
    String githubUsername,
  ) async {}
}

class GithubWorkspaceDataSourceImpl implements GithubWorkspaceDataSource {
  final ApiClientInterface? apiClient;
  final ApiEndpoints? apiEndpoints;
  final OrgRepositoryLister _listRepositories;

  GithubWorkspaceDataSourceImpl({
    this.apiClient,
    this.apiEndpoints,
    OrgRepositoryLister? listRepositories,
    FirebaseFunctions? functions,
  }) : _listRepositories =
           listRepositories ??
           _firebaseRepoLister(functions ?? FirebaseFunctions.instance);

  static OrgRepositoryLister _firebaseRepoLister(FirebaseFunctions functions) {
    return (orgName) async {
      try {
        final result = await functions
            .httpsCallable('list_org_app_repositories')
            .call({'org': orgName});
        final raw = result.data;
        final repos = raw is Map ? raw['repositories'] : null;
        if (repos is! List) return <Map<String, dynamic>>[];
        return repos
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      } on FirebaseFunctionsException catch (error) {
        final message = error.message?.trim();
        // Intentional product copy — ValidationFailure keeps it trusted.
        throw ValidationFailure(
          (message != null && message.isNotEmpty)
              ? message
              : 'Install the Dev Hub GitHub App on this organization, then refresh the repository list.',
        );
      }
    };
  }

  @override
  Future<List<RepositoryModel>> getRepositories({
    required String orgName,
    required String accessToken,
  }) async {
    if (orgName.trim().isEmpty) {
      throw ValidationFailure('Choose an organization first.');
    }
    final repos = await _listRepositories(orgName.trim());
    return repos.map(RepositoryModel.fromMap).toList();
  }

  @override
  Future<List<UserModel>> searchMember({
    required String username,
    required String accessToken,
  }) async {
    final client = apiClient;
    final endpoints = apiEndpoints;
    if (client == null || endpoints == null) {
      throw Failure('GitHub search is not available.');
    }
    final String endpoint = endpoints.searchUserEndpoint(userName: username);
    final apiParams = ApiParams(accessToken: accessToken, endpoint: endpoint);

    final result = await client.get(apiParams);

    return result.fold((failure) => throw failure, (response) {
      final validated = ApiResponseValidator.validate(response);
      return validated.fold((failure) => throw failure, (res) {
        return (res.data['items'] as List)
            .map((user) => UserModel.fromMap(user as Map<String, dynamic>))
            .toList();
      });
    });
  }

  @override
  Future<List<UserModel>> getRepoCollaborators(
    String ownerNameWithRepoName,
  ) async {
    final client = apiClient;
    final endpoints = apiEndpoints;
    if (client == null || endpoints == null) {
      throw Failure('Repository collaborators are not available.');
    }
    final String endpoint = endpoints.getRepoCollaboratorsEndpoint(
      ownerNameWithRepoName: ownerNameWithRepoName,
    );
    final apiParams = ApiParams(endpoint: endpoint);

    final result = await client.get(apiParams);
    return result.fold((failure) => throw failure, (collaborators) {
      final List<UserModel> collaboratorsList = [];
      for (Map<String, dynamic> collaborator
          in collaborators.data as List<dynamic>) {
        collaboratorsList.add(UserModel.fromMap(collaborator));
      }
      return collaboratorsList;
    });
  }

  @override
  Future<UserModel?> getAuthenticatedUser() async {
    final client = apiClient;
    final endpoints = apiEndpoints;
    if (client == null || endpoints == null) return null;
    final String endpoint = endpoints.getAuthenticatedUserEndpoint();
    final apiParams = ApiParams(endpoint: endpoint);

    final result = await client.get(apiParams);
    return result.fold((failure) => null, (response) {
      if (response.statusCode != 200) return null;
      return UserModel.fromMap(response.data as Map<String, dynamic>);
    });
  }

  @override
  Future<void> revokeRepoAccess(
    String repositoryName,
    String githubUsername,
  ) async {
    final client = apiClient;
    final endpoints = apiEndpoints;
    if (client == null || endpoints == null) {
      throw Failure('Could not change GitHub repository access.');
    }
    final String endpoint = endpoints.invokeRepoAccessEndpoint(
      ownerNameWithRepoName: repositoryName,
      username: githubUsername,
    );
    final params = ApiParams(endpoint: endpoint);

    final result = await client.delete(params);
    return result.fold((failure) => throw Exception(failure.message), (
      response,
    ) {
      final finalResponse = ApiResponseValidator.validate(
        response,
        validCodes: [204],
      );
      return finalResponse.fold(
        (failure) => throw Exception(failure.message),
        (response) => null,
      );
    });
  }
}

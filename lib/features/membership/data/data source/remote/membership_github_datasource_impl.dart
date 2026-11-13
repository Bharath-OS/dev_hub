import 'package:dev_hub/core/constants/api_endpoints.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/params/api_params.dart';
import 'package:dev_hub/features/membership/data/model/member_model.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/shared/data/datasources/local/token_manager.dart';
import 'package:dev_hub/shared/data/datasources/remote/api_client.dart';
import '../../../../../core/utils/api_response_validator.dart';
import '../../model/invited_user_model.dart';

abstract interface class MembershipGithubDatasource {
  Future<List<InvitedUserModel>> searchUserFromGitHub(String searchQuery);

  /// Grants or updates [username]'s permission on the repository. Returns the
  /// parsed member when GitHub returns a body (200/201); returns `null` when
  /// GitHub accepted the change but returned no body (204 No Content). Throws
  /// a [Failure] on any other outcome.
  Future<MemberEntity?> giveRepoAccess({
    required String username,
    required String role,
    required String ownerName,
    required String repoName,
    required String workspaceId,
    required String invitedBy,
  });

  /// Reads the effective permission [username] currently has on the repository.
  /// Returns a normalized GitHub permission value (`pull`, `push`, `triage`,
  /// `maintain`, `admin`) or an empty string when the user has no access.
  Future<String> getUserRepoPermission({
    required String orgNameWithRepoName,
    required String username,
  });

  /// Fetches [username]'s public GitHub profile (`GET /users/{username}`).
  /// Returns `null` when the user cannot be found or the request fails.
  /// Supplies the authoritative GitHub numeric user id and public email, which
  /// a bodiless `204` collaborator response does not include.
  Future<InvitedUserModel?> fetchGithubUserProfile({
    required String username,
  });

  Future<bool> checkRepoAccess({
    required String orgNameWithRepoName,
    required username,
    required userRole
  });

  /// Adds or updates [username] on the GitHub team identified by [teamSlug].
  /// [role] must be `member` or `maintainer`. Returns the membership `state`
  /// (`active` / `pending`) from GitHub, or throws [Failure].
  Future<String> addOrUpdateTeamMembership({
    required String orgName,
    required String teamSlug,
    required String username,
    required String role,
  });

  /// Returns the current team membership role for [username], or empty when
  /// the user is not on the team (`404`).
  Future<String> getTeamMembershipRole({
    required String orgName,
    required String teamSlug,
    required String username,
  });

  /// Removes [username] from the GitHub team. Succeeds on `204`.
  Future<void> removeTeamMembership({
    required String orgName,
    required String teamSlug,
    required String username,
  });
}

class MembershipGithubDatasourceImpl implements MembershipGithubDatasource {
  final ApiClientInterface _apiClient;
  final TokenManager _tokenManager;
  final ApiEndpoints _apiEndpoints;
  MembershipGithubDatasourceImpl({
    required this._apiClient,
    required this._tokenManager,
    required this._apiEndpoints,
  });

  @override
  Future<List<InvitedUserModel>> searchUserFromGitHub(
    String searchQuery,
  ) async {
    final String? accessToken = await _tokenManager.getToken();
    try {
      if (accessToken == null) {
        throw Exception('Could not find a valid access token');
      }
      final params = ApiParams(
        accessToken: accessToken,
        endpoint: _apiEndpoints.searchUserEndpoint(userName: searchQuery),
      );

      final result = await _apiClient.get(params);

      return await result.fold((failure) => throw Exception(failure.message), (
        response,
      ) {
        // Use the utility for standard 200/201 validation
        final validated = ApiResponseValidator.validate(response);

        return validated.fold((failure) => throw Exception(failure.message), (
          res,
        ) {
          final Map<String, dynamic> data = res.data as Map<String, dynamic>;
          return (data['items'] as List)
              .map(
                (user) =>
                    InvitedUserModel.fromMap(user as Map<String, dynamic>),
              )
              .toList();
        });
      });
    } catch (error) {
      throw Exception(error.toString());
    }
  }

  @override
  Future<MemberEntity?> giveRepoAccess({
    required String username,
    required String role,
    required String ownerName,
    required String repoName,
    required String workspaceId,
    required String invitedBy,
  }) async {
    try {
      // GitHub's collaborators endpoint expects a `permission` field. An
      // unknown field (such as `role`) is ignored and the request falls back
      // to GitHub's default write permission, which made Team Lead land on
      // Write. Sending `permission` makes the requested role apply.
      final Map<String, String> data = {'permission': role};
      final params = ApiParams(
        endpoint: _apiEndpoints.giveRepositoryAccessEndpoint(
          ownerName: ownerName,
          username: username,
          repoName: repoName,
        ),
        data: data,
      );
final result = await _apiClient.put(params);
      return await result.fold((failure) => throw Exception(failure.message), (
        response,
      ) {
        // GitHub returns:
        //  • 200 OK    — an existing collaborator's permission was updated.
        //  • 201 Created  — a new collaborator invitation was created.
        //    (both include the collaborator/invitation object as the body)
        //  • 204 No Content — the access is in effect but no body is returned,
        //    so we signal success via `null` and let the caller build the
        //    member record from the parameters it already has.
        if (response.statusCode == 204) {
          return null;
        }
        return ApiResponseValidator.validate(
          response,
          validCodes: [200, 201],
        ).fold((failure) => throw failure, (success) {
          final map = response.data as Map<String, dynamic>;
          return MemberModel.fromMap(
            map: map,
            workspaceId: workspaceId,
            role: role,
            invitedBy: invitedBy,
          );
        });
      });
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<String> getUserRepoPermission({
    required String orgNameWithRepoName,
    required String username,
  }) async {
    final String? accessToken = await _tokenManager.getToken();
    final result = await _apiClient.get(
      ApiParams(
        accessToken: accessToken,
        endpoint: _apiEndpoints.checkUserRepoStatusEndpoint(
          username: username,
          orgNameWithRepoName: orgNameWithRepoName,
        ),
      ),
    );
    return result.fold((error) => throw Failure(error.message), (response) {
      if (response.statusCode != 200) return '';
      final data = response.data as Map<String, dynamic>;
      final raw = ((data['role_name'] ?? data['permission'])?.toString() ?? '');
      return _normalizePermission(raw.toLowerCase());
    });
  }

  @override
  Future<InvitedUserModel?> fetchGithubUserProfile({
    required String username,
  }) async {
    final String? accessToken = await _tokenManager.getToken();
    if (accessToken == null) {
      return null;
    }
    try {
      final result = await _apiClient.get(
        ApiParams(
          accessToken: accessToken,
          endpoint: _apiEndpoints.getUserProfileEndpoint(username: username),
        ),
      );
      return await result.fold(
        (failure) => null,
        (response) {
          if (response.statusCode != 200) return null;
          final data = response.data as Map<String, dynamic>;
          return InvitedUserModel.fromMap(data);
        },
      );
    } catch (e) {
      return null;
    }
  }

  /// Maps GitHub's permission labels to canonical GitHub API values.
  String _normalizePermission(String raw) {
    switch (raw) {
      case 'read':
      case 'pull':
        return 'pull';
      case 'write':
      case 'push':
        return 'push';
      case 'triage':
        return 'triage';
      case 'maintain':
        return 'maintain';
      case 'admin':
        return 'admin';
      default:
        return '';
    }
  }

  @override
  Future<bool> checkRepoAccess({
    required String orgNameWithRepoName,
    required username,
    required userRole
  }) async {
    // Reuse the normalized permission lookup so the comparison uses GitHub's
    // canonical values (pull/push/triage/maintain/admin) on both sides. This
    // supersedes the previous raw comparison against labels like `read`/`write`.
    final permission = await getUserRepoPermission(
      orgNameWithRepoName: orgNameWithRepoName,
      username: username as String? ?? '',
    );
    return permission.isNotEmpty && permission == userRole;
  }

  @override
  Future<String> addOrUpdateTeamMembership({
    required String orgName,
    required String teamSlug,
    required String username,
    required String role,
  }) async {
    if (orgName.trim().isEmpty ||
        teamSlug.trim().isEmpty ||
        username.trim().isEmpty) {
      throw Failure(
        'Missing org, team slug, or username for GitHub team role update.',
      );
    }
    final String? accessToken = await _tokenManager.getToken();
    if (accessToken == null) {
      throw Failure('Could not find a valid access token');
    }
    final normalizedRole =
        role == 'maintainer' ? 'maintainer' : 'member';
    final result = await _apiClient.put(
      ApiParams(
        accessToken: accessToken,
        endpoint: _apiEndpoints.addOrUpdateTeamMembershipEndpoint(
          orgName: orgName.trim(),
          teamSlug: teamSlug.trim(),
          username: username.trim(),
        ),
        data: {'role': normalizedRole},
      ),
    );
    return result.fold(
      (failure) => throw Failure(failure.message),
      (response) {
        return ApiResponseValidator.validate(
          response,
          // GitHub documents 200; accept 201 defensively.
          validCodes: const [200, 201],
        ).fold(
          (failure) => throw Failure(
            'GitHub team role update failed for @$username: ${failure.message}',
          ),
          (ok) {
            final data = ok.data;
            if (data is Map) {
              final applied = (data['role'] ?? '').toString();
              if (applied.isNotEmpty && applied != normalizedRole) {
                throw Failure(
                  'GitHub did not apply $normalizedRole for @$username '
                  '(got $applied).',
                );
              }
              return (data['state'] ?? 'active').toString();
            }
            return 'active';
          },
        );
      },
    );
  }

  @override
  Future<String> getTeamMembershipRole({
    required String orgName,
    required String teamSlug,
    required String username,
  }) async {
    final String? accessToken = await _tokenManager.getToken();
    if (accessToken == null) {
      return '';
    }
    final result = await _apiClient.get(
      ApiParams(
        accessToken: accessToken,
        endpoint: _apiEndpoints.getTeamMembershipEndpoint(
          orgName: orgName,
          teamSlug: teamSlug,
          username: username,
        ),
      ),
    );
    return result.fold(
      (_) => '',
      (response) {
        if (response.statusCode == 404) return '';
        if (response.statusCode != 200) return '';
        final data = response.data;
        if (data is Map<String, dynamic>) {
          return (data['role'] ?? '').toString();
        }
        return '';
      },
    );
  }

  @override
  Future<void> removeTeamMembership({
    required String orgName,
    required String teamSlug,
    required String username,
  }) async {
    final String? accessToken = await _tokenManager.getToken();
    if (accessToken == null) {
      throw Failure('Could not find a valid access token');
    }
    final result = await _apiClient.delete(
      ApiParams(
        accessToken: accessToken,
        endpoint: _apiEndpoints.removeTeamMembershipEndpoint(
          orgName: orgName,
          teamSlug: teamSlug,
          username: username,
        ),
      ),
    );
    result.fold(
      (failure) => throw Failure(failure.message),
      (response) {
        if (response.statusCode != 204 && response.statusCode != 200) {
          throw Failure(
            'Failed to remove @$username from team '
            '(status ${response.statusCode}).',
          );
        }
      },
    );
  }
}

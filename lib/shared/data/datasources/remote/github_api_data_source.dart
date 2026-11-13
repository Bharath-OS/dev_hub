import 'package:dev_hub/core/params/api_params.dart';
import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../features/auth/domain/entities/user_entity.dart';
import 'api_client.dart';

class GithubApiDataSource {
  final ApiClientInterface _client;

  // ignore: prefer_initializing_formals
  GithubApiDataSource({required ApiClientInterface client}) : _client = client;

  /// Fetches all organizations the authenticated user belongs to as an
  /// official organization Member or Admin/Owner.
  ///
  /// Uses `/user/memberships/orgs` which is dedicated to the authenticated user
  /// and returns both the organization and the user's role ('admin' or 'member')
  /// in a single call without requiring organization owner privileges.
  Future<Either<Failure, List<GitHubOrgInfo>>> getOrganizations({
    required String githubUsername,
    required String accessToken,
  }) async {
    final Map<String, GitHubOrgInfo> orgsMap = {};

    // 1. Fetch official organization memberships (works for both admins and members)
    final membershipsResult = await _client.get(
      ApiParams(
        accessToken: accessToken,
        endpoint: "/user/memberships/orgs?state=active&per_page=100",
      ),
    );

    membershipsResult.fold(
      (failure) {
        debugPrint(
          "[GithubApiDataSource] /user/memberships/orgs failed: ${failure.message}",
        );
      },
      (response) {
        if (response.data is List) {
          for (final item in (response.data as List)) {
            final org = item['organization'];
            if (org is Map) {
              final id = org['id']?.toString() ?? '';
              final login = org['login']?.toString() ?? '';
              if (id.isNotEmpty && login.isNotEmpty) {
                orgsMap[id] = GitHubOrgInfo(
                  id: id,
                  login: login,
                  avatarUrl: org['avatar_url']?.toString() ?? '',
                  role: item['role']?.toString() ?? 'member',
                  state: item['state']?.toString() ?? 'active',
                );
              }
            }
          }
        }
      },
    );

    // 2. Query /user/orgs as a complementary source so no organization is missed
    final orgsResult = await _client.get(
      ApiParams(
        accessToken: accessToken,
        endpoint: "/user/orgs?per_page=100",
      ),
    );

    orgsResult.fold(
      (failure) {
        debugPrint(
          "[GithubApiDataSource] /user/orgs failed: ${failure.message}",
        );
      },
      (response) {
        if (response.data is List) {
          for (final org in (response.data as List)) {
            if (org is Map) {
              final id = org['id']?.toString() ?? '';
              final login = org['login']?.toString() ?? '';
              if (id.isNotEmpty && login.isNotEmpty && !orgsMap.containsKey(id)) {
                // If role was not provided by memberships, default to member rather than dropping
                orgsMap[id] = GitHubOrgInfo(
                  id: id,
                  login: login,
                  avatarUrl: org['avatar_url']?.toString() ?? '',
                  role: 'member',
                  state: 'active',
                );
              }
            }
          }
        }
      },
    );

    // If both failed and we found no organizations, return the failure
    if (orgsMap.isEmpty) {
      if (membershipsResult.isLeft() && orgsResult.isLeft()) {
        return left(
          membershipsResult.getLeft().toNullable() ??
              Failure('Failed to fetch user organizations'),
        );
      }
    }

    return right(orgsMap.values.toList());
  }

  /// Gets the authenticated user's role in a specific organization using
  /// `/user/memberships/orgs/{org}`, which does not require admin privileges.
  Future<Either<Failure, Map<String, String>>> getUserRoleInOrg({
    required String orgName,
    required String githubUsername,
    required String accessToken,
  }) async {
    final membershipEndpoint = "/user/memberships/orgs/$orgName";
    final result = await _client.get(
      ApiParams(accessToken: accessToken, endpoint: membershipEndpoint),
    );

    return result.fold(
      (failure) => left(failure),
      (response) {
        final Map<String, dynamic> roleMap =
            (response.data is Map) ? Map.from(response.data as Map) : {};
        return right({
          'role': roleMap['role']?.toString() ?? 'member',
          'state': roleMap['state']?.toString() ?? 'active',
        });
      },
    );
  }
}


import 'package:dev_hub/core/params/api_params.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../features/auth/domain/entities/user_entity.dart';
import 'api_client.dart';

/// GitHub profile fields used to finish sign-in when Firebase leaves them empty.
class GitHubSignedInProfile {
  final int githubId;
  final String login;
  final String name;
  final String email;
  final String avatarUrl;

  const GitHubSignedInProfile({
    required this.githubId,
    required this.login,
    required this.name,
    required this.email,
    required this.avatarUrl,
  });
}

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
      ApiParams(accessToken: accessToken, endpoint: "/user/orgs?per_page=100"),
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
              if (id.isNotEmpty &&
                  login.isNotEmpty &&
                  !orgsMap.containsKey(id)) {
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

  /// Reads the signed-in GitHub profile. `/user` omits a private email, so a
  /// missing address is loaded from `/user/emails`.
  Future<Either<Failure, GitHubSignedInProfile>> getSignedInProfile({
    required String accessToken,
  }) async {
    final userResult = await _client.get(
      ApiParams(accessToken: accessToken, endpoint: '/user'),
    );
    final userFailure = userResult.fold<Failure?>(
      (failure) => failure,
      (response) => _statusFailure(response),
    );
    if (userFailure != null) return left(userFailure);

    final userResponse = userResult.getRight().toNullable();
    final userData = userResponse?.data;
    if (userData is! Map) return left(ServerFailure());

    final githubId = _positiveInt(userData['id']);
    final login = userData['login']?.toString().trim() ?? '';
    if (githubId == null || login.isEmpty) return left(ServerFailure());

    var email = userData['email']?.toString().trim() ?? '';
    if (email.isEmpty) {
      final emailsResult = await _client.get(
        ApiParams(accessToken: accessToken, endpoint: '/user/emails'),
      );
      email = emailsResult.fold((_) => '', (response) {
        if (_statusFailure(response) != null) return '';
        return _primaryEmail(response.data);
      });
    }

    return right(
      GitHubSignedInProfile(
        githubId: githubId,
        login: login,
        name: userData['name']?.toString().trim() ?? '',
        email: email,
        avatarUrl: userData['avatar_url']?.toString().trim() ?? '',
      ),
    );
  }

  Failure? _statusFailure(Response<dynamic> response) {
    final status = response.statusCode ?? 0;
    if (status >= 200 && status < 300) return null;
    if (status == 401 || status == 403) return PermissionFailure();
    if (status == 404) return NotFoundFailure();
    return ServerFailure();
  }

  int? _positiveInt(Object? value) {
    if (value is int && value > 0) return value;
    final parsed = int.tryParse(value?.toString() ?? '');
    if (parsed == null || parsed <= 0) return null;
    return parsed;
  }

  String _primaryEmail(Object? data) {
    if (data is! List) return '';
    String fallback = '';
    for (final item in data) {
      if (item is! Map) continue;
      final email = item['email']?.toString().trim() ?? '';
      if (email.isEmpty) continue;
      final verified = item['verified'] == true;
      final primary = item['primary'] == true;
      if (primary && verified) return email;
      if (fallback.isEmpty && (primary || verified)) fallback = email;
    }
    return fallback;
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

    return result.fold((failure) => left(failure), (response) {
      final Map<String, dynamic> roleMap = (response.data is Map)
          ? Map.from(response.data as Map)
          : {};
      return right({
        'role': roleMap['role']?.toString() ?? 'member',
        'state': roleMap['state']?.toString() ?? 'active',
      });
    });
  }
}

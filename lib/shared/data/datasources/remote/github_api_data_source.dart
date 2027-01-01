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

  /// Fetches every organization the authenticated user belongs to as a
  /// member, admin, or owner.
  ///
  /// Uses `/user/memberships/orgs` which returns the organization and the
  /// user's role in a single call. `/user/orgs` is merged in so a membership
  /// the first call omitted is still listed. Repository count is not a filter.
  Future<Either<Failure, List<GitHubOrgInfo>>> getOrganizations({
    required String githubUsername,
    required String accessToken,
  }) async {
    final Map<String, GitHubOrgInfo> orgsMap = {};

    final membershipsResult = await _getAllPages(
      accessToken: accessToken,
      endpoint: '/user/memberships/orgs?state=active&per_page=100',
    );
    final membershipFailure = membershipsResult.fold<Failure?>(
      (failure) => failure,
      (pages) {
        for (final item in pages) {
          if (item is! Map) continue;
          final org = item['organization'];
          if (org is! Map) continue;
          final id = org['id']?.toString() ?? '';
          final login = org['login']?.toString() ?? '';
          if (id.isEmpty || login.isEmpty) continue;
          orgsMap[id] = GitHubOrgInfo(
            id: id,
            login: login,
            avatarUrl: org['avatar_url']?.toString() ?? '',
            role: item['role']?.toString() ?? 'member',
            state: item['state']?.toString() ?? 'active',
          );
        }
        return null;
      },
    );
    if (membershipFailure != null) {
      debugPrint(
        '[GithubApiDataSource] /user/memberships/orgs failed: ${membershipFailure.message}',
      );
      return left(membershipFailure);
    }

    final orgsResult = await _getAllPages(
      accessToken: accessToken,
      endpoint: '/user/orgs?per_page=100',
    );
    final orgsFailure = orgsResult.fold<Failure?>(
      (failure) {
        debugPrint(
          '[GithubApiDataSource] /user/orgs failed: ${failure.message}',
        );
        return failure;
      },
      (pages) {
        for (final org in pages) {
          if (org is! Map) continue;
          final id = org['id']?.toString() ?? '';
          final login = org['login']?.toString() ?? '';
          if (id.isEmpty || login.isEmpty || orgsMap.containsKey(id)) continue;
          orgsMap[id] = GitHubOrgInfo(
            id: id,
            login: login,
            avatarUrl: org['avatar_url']?.toString() ?? '',
            role: 'member',
            state: 'active',
          );
        }
        return null;
      },
    );

    if (orgsMap.isEmpty && orgsFailure != null) {
      return left(orgsFailure);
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

  Future<Either<Failure, List<dynamic>>> _getAllPages({
    required String accessToken,
    required String endpoint,
  }) async {
    final items = <dynamic>[];
    var page = 1;
    while (true) {
      final pageEndpoint = RegExp(r'(^|[?&])page=').hasMatch(endpoint)
          ? endpoint
          : '$endpoint&page=$page';
      final result = await _client.get(
        ApiParams(accessToken: accessToken, endpoint: pageEndpoint),
      );
      final failure = result.fold<Failure?>((failure) => failure, (response) {
        final status = response.statusCode ?? 0;
        if (status < 200 || status >= 300) {
          return _failureForStatus(status);
        }
        if (response.data is List) {
          items.addAll(response.data as List);
        }
        return null;
      });
      if (failure != null) return left(failure);

      final response = result.getRight().toNullable();
      if (response == null || !_hasNextPage(response)) break;
      page++;
      if (page > 20) break;
    }
    return right(items);
  }

  bool _hasNextPage(Response<dynamic> response) {
    final link = response.headers.value('link');
    if (link == null || link.isEmpty) return false;
    return link.contains('rel="next"') || link.contains("rel='next'");
  }

  Failure? _statusFailure(Response<dynamic> response) {
    final status = response.statusCode ?? 0;
    if (status >= 200 && status < 300) return null;
    return _failureForStatus(status);
  }

  Failure _failureForStatus(int status) {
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

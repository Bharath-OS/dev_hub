import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/params/api_params.dart';
import 'package:dev_hub/shared/data/datasources/remote/api_client.dart';
import 'package:dev_hub/shared/data/datasources/remote/github_api_data_source.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

class _FakeApiClient implements ApiClientInterface {
  _FakeApiClient(this._handler);

  final Future<Either<Failure, Response<dynamic>>> Function(ApiParams params)
  _handler;
  final List<String> endpoints = [];

  @override
  Future<Either<Failure, Response<dynamic>>> get(ApiParams params) {
    endpoints.add(params.endpoint);
    return _handler(params);
  }

  @override
  Future<Either<Failure, Response<dynamic>>> post(ApiParams params) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, Response<dynamic>>> put(ApiParams params) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, Response<dynamic>>> patch(ApiParams params) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, Response<dynamic>>> delete(ApiParams params) =>
      throw UnimplementedError();
}

Response<dynamic> _ok(
  String endpoint,
  dynamic data, {
  Map<String, List<String>>? headers,
}) {
  return Response<dynamic>(
    requestOptions: RequestOptions(path: endpoint),
    statusCode: 200,
    data: data,
    headers: Headers.fromMap(headers ?? const {}),
  );
}

Map<String, dynamic> _membership({
  required int id,
  required String login,
  required String role,
}) {
  return {
    'role': role,
    'state': 'active',
    'organization': {'id': id, 'login': login, 'avatar_url': ''},
  };
}

void main() {
  test(
    'merges memberships and user orgs and keeps a member organization',
    () async {
      final client = _FakeApiClient((params) async {
        if (params.endpoint.startsWith('/user/memberships/orgs')) {
          return right(
            _ok(params.endpoint, [
              _membership(id: 1, login: 'acme', role: 'admin'),
            ]),
          );
        }
        return right(
          _ok(params.endpoint, [
            {'id': 2, 'login': 'beta', 'avatar_url': ''},
          ]),
        );
      });

      final result = await GithubApiDataSource(
        client: client,
      ).getOrganizations(githubUsername: 'ada', accessToken: 'token');

      final orgs = result.getRight().toNullable()!;
      expect(orgs.map((org) => org.login), containsAll(['acme', 'beta']));
      expect(orgs.firstWhere((org) => org.login == 'beta').role, 'member');
    },
  );

  test('follows the next page of organization memberships', () async {
    final client = _FakeApiClient((params) async {
      if (params.endpoint.contains('/user/memberships/orgs') &&
          params.endpoint.contains('page=2')) {
        return right(
          _ok(params.endpoint, [
            _membership(id: 2, login: 'beta', role: 'member'),
          ]),
        );
      }
      if (params.endpoint.startsWith('/user/memberships/orgs')) {
        return right(
          _ok(
            params.endpoint,
            [_membership(id: 1, login: 'acme', role: 'admin')],
            headers: {
              'link': [
                '<https://api.github.com/user/memberships/orgs?page=2>; rel="next"',
              ],
            },
          ),
        );
      }
      return right(_ok(params.endpoint, const []));
    });

    final result = await GithubApiDataSource(
      client: client,
    ).getOrganizations(githubUsername: 'ada', accessToken: 'token');

    final orgs = result.getRight().toNullable()!;
    expect(orgs.map((org) => org.login), containsAll(['acme', 'beta']));
    expect(
      client.endpoints.any((endpoint) => endpoint.contains('page=2')),
      isTrue,
    );
  });

  test(
    'memberships failure is an error instead of a partial org list',
    () async {
      final client = _FakeApiClient((params) async {
        if (params.endpoint.startsWith('/user/memberships/orgs')) {
          return left(ServerFailure('memberships unavailable'));
        }
        return right(
          _ok(params.endpoint, [
            {'id': 1, 'login': 'acme', 'avatar_url': ''},
          ]),
        );
      });

      final result = await GithubApiDataSource(
        client: client,
      ).getOrganizations(githubUsername: 'ada', accessToken: 'token');

      expect(result.isLeft(), isTrue);
    },
  );
}

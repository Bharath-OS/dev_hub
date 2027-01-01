import 'package:dev_hub/features/auth/data/datasource/local/auth_local_database_impl.dart';
import 'package:dev_hub/features/auth/data/datasource/remote/auth_remote_database_impl.dart';
import 'package:dev_hub/features/auth/data/repository/org_repository_impl.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/shared/data/datasources/local/token_manager.dart';
import 'package:dev_hub/shared/data/datasources/remote/github_api_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class _MockGithub extends Mock implements GithubApiDataSource {}

class _MockTokens extends Mock implements TokenManager {}

class _MockRemote extends Mock implements AuthRemoteDatabaseImpl {}

class _MockLocal extends Mock implements AuthLocalDatabaseImpl {}

UserEntity _user() => UserEntity(
  id: 'uid-1',
  githubId: 7,
  githubUsername: 'ada',
  displayName: 'Ada',
  email: 'ada@example.com',
  avatarUrl: '',
  subscription: null,
  createdAt: DateTime(2026),
  lastSeen: DateTime(2026),
);

void main() {
  late _MockGithub github;
  late _MockTokens tokens;
  late _MockRemote remote;
  late _MockLocal local;
  late OrgRepositoryImpl repo;

  setUp(() {
    github = _MockGithub();
    tokens = _MockTokens();
    remote = _MockRemote();
    local = _MockLocal();
    repo = OrgRepositoryImpl(
      githubApiDataSource: github,
      tokenManager: tokens,
      remoteDB: remote,
      localDB: local,
    );
    when(() => tokens.getToken()).thenAnswer((_) async => 'token');
    when(
      () => remote.updateUser(
        userId: any(named: 'userId'),
        fields: any(named: 'fields'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => local.setIsLoggedIn(value: any(named: 'value')),
    ).thenAnswer((_) async {});
  });

  test('allOrganizations stores member and admin organizations', () async {
    when(
      () => github.getOrganizations(
        githubUsername: any(named: 'githubUsername'),
        accessToken: any(named: 'accessToken'),
      ),
    ).thenAnswer(
      (_) async => right([
        GitHubOrgInfo(id: '1', login: 'acme', avatarUrl: '', role: 'admin'),
        GitHubOrgInfo(id: '2', login: 'beta', avatarUrl: '', role: 'member'),
      ]),
    );

    final result = await repo.fetchOrganizations(_user());
    final user = result.getRight().toNullable()!;

    expect(user.allOrganizations!.map((org) => org.login), ['acme', 'beta']);
    expect(user.ownOrganizations!.map((org) => org.login), ['acme']);

    final captured =
        verify(
              () => remote.updateUser(
                userId: 'uid-1',
                fields: captureAny(named: 'fields'),
              ),
            ).captured.single
            as Map<String, dynamic>;
    final saved = captured['allOrganizations'] as List<dynamic>;
    expect(saved, hasLength(2));
  });
}

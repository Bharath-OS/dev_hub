import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/workspace/data/Datasource/github_workspace_datasource.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('repository list comes from the GitHub App installation', () async {
    final datasource = GithubWorkspaceDataSourceImpl(
      listRepositories: (org) async => [
        {
          'id': 1,
          'name': 'app',
          'full_name': 'acme/app',
          'private': true,
          'html_url': 'https://github.com/acme/app',
          'description': null,
          'fork': false,
          'url': 'https://api.github.com/repos/acme/app',
          'forks_count': 0,
          'open_issues_count': 0,
          'visibility': 'private',
          'created_at': '2026-01-01T00:00:00Z',
          'updated_at': '2026-01-02T00:00:00Z',
          'pushed_at': '2026-01-02T00:00:00Z',
          'permissions': {'admin': true},
          'owner': {
            'login': 'acme',
            'id': 9,
            'avatar_url': '',
            'html_url': 'https://github.com/acme',
          },
        },
      ],
    );

    final repos = await datasource.getRepositories(
      orgName: 'acme',
      accessToken: 'unused-user-token',
    );
    expect(repos.single.fullName, 'acme/app');
    expect(repos.single.isPrivate, isTrue);
  });

  test('missing GitHub App installation returns a plain message', () async {
    final datasource = GithubWorkspaceDataSourceImpl(
      listRepositories: (org) async {
        throw Failure(
          'Install the Dev Hub GitHub App on this organization, then refresh the repository list.',
        );
      },
    );

    expect(
      () => datasource.getRepositories(orgName: 'acme', accessToken: 'token'),
      throwsA(
        isA<Failure>().having(
          (failure) => failure.message,
          'message',
          contains('GitHub App'),
        ),
      ),
    );
  });

  test('blank organization is rejected', () async {
    final datasource = GithubWorkspaceDataSourceImpl(
      listRepositories: (org) async => [],
    );
    expect(
      () => datasource.getRepositories(orgName: '  ', accessToken: 'token'),
      throwsA(isA<Failure>()),
    );
  });
}

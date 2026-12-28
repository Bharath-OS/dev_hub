import 'package:cloud_functions/cloud_functions.dart';
import 'package:dev_hub/features/github_app/data/datasource/github_app_callable_errors.dart';
import 'package:dev_hub/features/github_app/data/datasource/github_app_remote_datasource.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('mapGitHubAppCallableError', () {
    test('maps by code and ignores callable raw message', () {
      final error = FirebaseFunctionsException(
        code: 'failed-precondition',
        message: 'internal dump: missing installation for org_xyz',
      );
      expect(
        mapGitHubAppCallableError(error),
        contains('not installed on this organization'),
      );
      expect(mapGitHubAppCallableError(error), isNot(contains('org_xyz')));
    });

    test('permission denied without message is actionable for admins', () {
      final error = FirebaseFunctionsException(
        code: 'permission-denied',
        message: 'RAW_INTERNAL_ONLY_ADMINS',
      );
      expect(mapGitHubAppCallableError(error), contains('workspace admin'));
      expect(mapGitHubAppCallableError(error), isNot(contains('RAW_INTERNAL')));
    });

    test('raw firebase dumps are replaced with generic friendly copy', () {
      final error = FirebaseFunctionsException(
        code: 'unknown',
        message:
            'FirebaseFunctionsException: [firebase_functions/internal] INTERNAL',
      );
      expect(
        mapGitHubAppCallableError(error),
        'Could not complete that GitHub App action. Try again.',
      );
    });

    test('unmapped INTERNAL code never returns raw server text', () {
      final error = FirebaseFunctionsException(
        code: 'internal',
        message: 'Secret upstream stack trace for admins only',
      );
      expect(
        mapGitHubAppCallableError(error),
        'Could not complete that GitHub App action. Try again.',
      );
      expect(
        mapGitHubAppCallableError(error),
        isNot(contains('Secret upstream')),
      );
    });
  });

  group('GitHubAppRemoteDatasourceImpl', () {
    test('prepareInstall returns install URL', () async {
      final datasource = GitHubAppRemoteDatasourceImpl(
        call: (name, data) async {
          expect(name, 'prepare_github_app_install');
          expect(data['workspaceId'], 'ws-1');
          return {
            'installUrl': 'https://github.com/apps/dev-hub/installations/new',
            'state': 'signed',
          };
        },
      );

      final result = await datasource.prepareInstall('ws-1');
      expect(result.isRight(), isTrue);
      result.fold((_) => fail('expected right'), (value) {
        expect(value.installUrl, contains('github.com'));
        expect(value.state, 'signed');
      });
    });

    test('prepareInstall maps permission denied to plain language', () async {
      final datasource = GitHubAppRemoteDatasourceImpl(
        call: (name, data) async {
          throw FirebaseFunctionsException(
            code: 'permission-denied',
            message: 'Only workspace admins can connect the GitHub App',
          );
        },
      );

      final result = await datasource.prepareInstall('ws-1');
      expect(result.isLeft(), isTrue);
      result.fold((failure) {
        expect(failure.message, contains('admin'));
      }, (_) => fail('expected left'));
    });

    test('refreshInstallation parses installation payload', () async {
      final datasource = GitHubAppRemoteDatasourceImpl(
        call: (name, data) async {
          expect(name, 'refresh_github_app_installation');
          return {
            'installation': {
              'installationId': 99,
              'accountLogin': 'acme',
              'status': 'active',
              'repositorySelection': 'all',
              'accessibleRepositories': [
                {'id': 1, 'fullName': 'acme/app', 'name': 'app'},
              ],
            },
            'refreshed': true,
          };
        },
      );

      final result = await datasource.refreshInstallation('ws-1');
      expect(result.isRight(), isTrue);
      result.fold((_) => fail('expected right'), (model) {
        expect(model.installationId, 99);
        expect(model.status, GitHubAppInstallationStatus.active);
        expect(model.accessibleRepositories.single.fullName, 'acme/app');
      });
    });

    test('syncTeam returns updated count', () async {
      final datasource = GitHubAppRemoteDatasourceImpl(
        call: (name, data) async {
          expect(name, 'sync_team_github');
          return {'updated': 3};
        },
      );

      final result = await datasource.syncTeam(
        workspaceId: 'ws-1',
        teamId: '7',
      );
      result.fold((failure) => fail(failure.message), (count) {
        expect(count, 3);
      });
    });
  });
}

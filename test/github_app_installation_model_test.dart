import 'package:dev_hub/features/github_app/data/model/github_app_installation_model.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fromMap parses active installation with repos', () {
    final model = GitHubAppInstallationModel.fromMap({
      'installationId': 42,
      'accountLogin': 'acme',
      'accountType': 'Organization',
      'status': 'active',
      'repositorySelection': 'selected',
      'accessibleRepositories': [
        {'id': 9, 'fullName': 'acme/app', 'name': 'app'},
      ],
      'pendingNewPermissions': false,
      'updatedAt': '2026-01-01T00:00:00.000Z',
    });

    expect(model.installationId, 42);
    expect(model.status, GitHubAppInstallationStatus.active);
    expect(model.accessibleRepositories.single.fullName, 'acme/app');
    expect(
      model.canAccessRepository(fullName: 'acme/app', repoId: 9),
      isTrue,
    );
    expect(model.canAccessRepository(fullName: 'acme/other'), isFalse);
  });

  test('pendingNewPermissions surfaces dedicated status', () {
    final model = GitHubAppInstallationModel.fromMap({
      'installationId': 1,
      'status': 'active',
      'pendingNewPermissions': true,
    });
    expect(model.status, GitHubAppInstallationStatus.pendingNewPermissions);
  });
}
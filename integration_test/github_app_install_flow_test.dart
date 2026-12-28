import 'dart:async';

import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/github_app/data/model/github_app_installation_model.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/domain/repository/github_app_repository.dart';
import 'package:dev_hub/features/github_app/domain/usecases/github_app_usecases.dart';
import 'package:dev_hub/features/github_app/presentation/pages/github_app_connect_screen.dart';
import 'package:dev_hub/features/github_app/presentation/providers/github_app_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:integration_test/integration_test.dart';

/// In-memory GitHub App backend for install → refresh → repos listed.
class _FlowRepo implements GitHubAppRepository {
  GitHubAppInstallationEntity _installation =
      const GitHubAppInstallationModel();
  final _updates = StreamController<GitHubAppInstallationEntity>.broadcast();

  @override
  Stream<GitHubAppInstallationEntity> watchInstallation(
    String workspaceId,
  ) async* {
    yield _installation;
    yield* _updates.stream;
  }

  @override
  Future<Either<Failure, String>> prepareInstallUrl(String workspaceId) async {
    return right('https://github.com/apps/dev-hub/installations/new');
  }

  @override
  Future<Either<Failure, GitHubAppInstallationEntity>> refreshInstallation(
    String workspaceId,
  ) async {
    if (_installation.status == GitHubAppInstallationStatus.notConnected) {
      return left(
        Failure(
          'Dev Hub GitHub App is not installed on this organization yet. '
          'Install it on GitHub, then tap Refresh status.',
        ),
      );
    }
    _updates.add(_installation);
    return right(_installation);
  }

  void linkInstallation() {
    _installation = const GitHubAppInstallationModel(
      installationId: 50,
      accountLogin: 'acme',
      status: GitHubAppInstallationStatus.active,
      repositorySelection: 'selected',
      accessibleRepositories: [
        GitHubAccessibleRepository(id: 1, fullName: 'acme/app', name: 'app'),
      ],
    );
  }

  @override
  Future<Either<Failure, int>> syncTeam({
    required String workspaceId,
    required String teamId,
  }) async => right(1);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('install flow refresh lists repositories after link', (
    tester,
  ) async {
    final repo = _FlowRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          watchGitHubAppInstallationUseCaseProvider.overrideWithValue(
            WatchGitHubAppInstallationUseCase(repo),
          ),
          prepareGitHubAppInstallUseCaseProvider.overrideWithValue(
            PrepareGitHubAppInstallUseCase(repo),
          ),
          refreshGitHubAppInstallationUseCaseProvider.overrideWithValue(
            RefreshGitHubAppInstallationUseCase(repo),
          ),
        ],
        child: const MaterialApp(
          home: GitHubAppConnectScreen(workspaceId: 'ws-flow'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('GitHub App not linked to this workspace'),
      findsOneWidget,
    );

    await tester.tap(find.text('Refresh status'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('not installed on this organization'),
      findsOneWidget,
    );

    repo.linkInstallation();
    await tester.tap(find.text('Refresh status'));
    await tester.pumpAndSettle();

    expect(find.text('Dev Hub GitHub App connected'), findsOneWidget);
    expect(find.textContaining('acme'), findsOneWidget);
    expect(find.textContaining('Connect'), findsNothing);
  });
}

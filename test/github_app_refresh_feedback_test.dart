import 'dart:async';

import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/github_app/data/model/github_app_installation_model.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/domain/repository/github_app_repository.dart';
import 'package:dev_hub/features/github_app/domain/usecases/github_app_usecases.dart';
import 'package:dev_hub/features/github_app/presentation/providers/github_app_providers.dart';
import 'package:dev_hub/features/github_app/presentation/widgets/github_app_status_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:material_ui/material_ui.dart';

class _DelayedRefreshRepo implements GitHubAppRepository {
  _DelayedRefreshRepo(this._completer);

  final Completer<void> _completer;
  static const _installation = GitHubAppInstallationModel(
    installationId: 1,
    accountLogin: 'acme',
    status: GitHubAppInstallationStatus.active,
    repositorySelection: 'all',
  );

  @override
  Stream<GitHubAppInstallationEntity> watchInstallation(String workspaceId) =>
      Stream.value(_installation);

  @override
  Future<Either<Failure, String>> prepareInstallUrl(String workspaceId) async =>
      right('https://github.com/install');

  @override
  Future<Either<Failure, GitHubAppInstallationEntity>> refreshInstallation(
    String workspaceId,
  ) async {
    await _completer.future;
    return right(_installation);
  }

  @override
  Future<Either<Failure, int>> syncTeam({
    required String workspaceId,
    required String teamId,
  }) async => right(0);
}

class _DelayedFailingRefreshRepo implements GitHubAppRepository {
  _DelayedFailingRefreshRepo(this._completer);

  final Completer<void> _completer;
  static const _installation = GitHubAppInstallationModel(
    installationId: 1,
    accountLogin: 'acme',
    status: GitHubAppInstallationStatus.active,
    repositorySelection: 'all',
  );

  @override
  Stream<GitHubAppInstallationEntity> watchInstallation(String workspaceId) =>
      Stream.value(_installation);

  @override
  Future<Either<Failure, String>> prepareInstallUrl(String workspaceId) async =>
      right('https://github.com/install');

  @override
  Future<Either<Failure, GitHubAppInstallationEntity>> refreshInstallation(
    String workspaceId,
  ) async {
    await _completer.future;
    return left(Failure('Refresh failed after navigate away'));
  }

  @override
  Future<Either<Failure, int>> syncTeam({
    required String workspaceId,
    required String teamId,
  }) async => right(0);
}

void main() {
  testWidgets('Refresh status shows spinner then same-screen snackbar', (
    tester,
  ) async {
    final completer = Completer<void>();
    final repo = _DelayedRefreshRepo(completer);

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
          syncTeamGitHubUseCaseProvider.overrideWithValue(
            SyncTeamGitHubUseCase(repo),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: GitHubAppStatusCard(workspaceId: 'ws')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final refresh = find.byKey(const Key('github-app-refresh-status'));
    expect(refresh, findsOneWidget);
    await tester.tap(refresh);
    await tester.pump();

    expect(
      find.descendant(
        of: refresh,
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );

    completer.complete();
    await tester.pumpAndSettle();
    expect(find.text('GitHub App status refreshed'), findsOneWidget);
    expect(
      find.descendant(
        of: refresh,
        matching: find.byType(CircularProgressIndicator),
      ),
      findsNothing,
    );
  });

  testWidgets(
    'refresh error still surfaces via root messenger after card unmounts',
    (tester) async {
      final completer = Completer<void>();
      final repo = _DelayedFailingRefreshRepo(completer);
      final showCard = ValueNotifier<bool>(true);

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
            syncTeamGitHubUseCaseProvider.overrideWithValue(
              SyncTeamGitHubUseCase(repo),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: ValueListenableBuilder<bool>(
                valueListenable: showCard,
                builder: (context, visible, _) {
                  if (!visible) {
                    return const Center(child: Text('navigated-away'));
                  }
                  return const GitHubAppStatusCard(workspaceId: 'ws');
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('github-app-refresh-status')));
      await tester.pump();

      showCard.value = false;
      await tester.pump();
      expect(find.text('navigated-away'), findsOneWidget);
      expect(find.byType(GitHubAppStatusCard), findsNothing);

      completer.complete();
      await tester.pumpAndSettle();

      expect(
        find.text('Could not complete that GitHub App action. Try again.'),
        findsOneWidget,
      );
      expect(find.text('Refresh failed after navigate away'), findsNothing);
    },
  );
}

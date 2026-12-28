import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/github_app/data/model/github_app_installation_model.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/domain/repository/github_app_repository.dart';
import 'package:dev_hub/features/github_app/domain/usecases/github_app_usecases.dart';
import 'package:dev_hub/features/github_app/presentation/providers/github_app_providers.dart';
import 'package:dev_hub/features/github_app/presentation/widgets/github_app_status_card.dart';
import 'package:dev_hub/shared/presentation/widgets/primary_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

class _FakeRepo implements GitHubAppRepository {
  @override
  Stream<GitHubAppInstallationEntity> watchInstallation(String workspaceId) =>
      Stream.value(const GitHubAppInstallationModel());

  @override
  Future<Either<Failure, String>> prepareInstallUrl(String workspaceId) async =>
      right('https://example.com');

  @override
  Future<Either<Failure, GitHubAppInstallationEntity>> refreshInstallation(
    String workspaceId,
  ) async => right(const GitHubAppInstallationModel());

  @override
  Future<Either<Failure, int>> syncTeam({
    required String workspaceId,
    required String teamId,
  }) async => right(0);
}

void main() {
  testWidgets('shows connect CTA when not connected', (tester) async {
    final repo = _FakeRepo();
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
          home: Scaffold(
            body: SingleChildScrollView(
              child: GitHubAppStatusCard(workspaceId: 'ws'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('GitHub App not linked to this workspace'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(PrimaryButton, 'Connect GitHub App'),
      findsOneWidget,
    );
    expect(find.text('Refresh status'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('refresh failure shows a plain error', (tester) async {
    final repo = _FailingRefreshRepo();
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
          home: Scaffold(
            body: SingleChildScrollView(
              child: GitHubAppStatusCard(workspaceId: 'ws'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Refresh status'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('not installed on this organization'),
      findsOneWidget,
    );
  });
}

class _FailingRefreshRepo extends _FakeRepo {
  @override
  Future<Either<Failure, GitHubAppInstallationEntity>> refreshInstallation(
    String workspaceId,
  ) async => left(
    Failure(
      'Dev Hub GitHub App is not installed on this organization yet. '
      'Install it on GitHub, then tap Refresh status.',
    ),
  );
}

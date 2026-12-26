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

class _ConfigurableRepo implements GitHubAppRepository {
  _ConfigurableRepo({required this.installation});

  final GitHubAppInstallationEntity installation;

  @override
  Stream<GitHubAppInstallationEntity> watchInstallation(String workspaceId) =>
      Stream.value(installation);

  @override
  Future<Either<Failure, String>> prepareInstallUrl(String workspaceId) async =>
      right('https://github.com/install');

  @override
  Future<Either<Failure, GitHubAppInstallationEntity>> refreshInstallation(
    String workspaceId,
  ) async => right(installation);

  @override
  Future<Either<Failure, int>> syncTeam({
    required String workspaceId,
    required String teamId,
  }) async => right(0);
}

ProviderScope _scope(GitHubAppRepository repo, Widget child) {
  return ProviderScope(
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
        body: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: child,
            ),
          ),
        ),
      ),
    ),
  );
}

class _AlwaysAwaiting extends GitHubAppAwaitingInstall {
  @override
  bool build() => true;
}

void main() {
  testWidgets('active installation shows org login without connect CTA', (
    tester,
  ) async {
    final repo = _ConfigurableRepo(
      installation: const GitHubAppInstallationModel(
        installationId: 1,
        accountLogin: 'acme',
        status: GitHubAppInstallationStatus.active,
        repositorySelection: 'all',
      ),
    );
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      _scope(repo, const GitHubAppStatusCard(workspaceId: 'ws')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dev Hub GitHub App connected'), findsOneWidget);
    expect(find.textContaining('acme'), findsOneWidget);
    expect(find.text('Connect GitHub App'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pending new permissions shows review copy', (tester) async {
    final repo = _ConfigurableRepo(
      installation: const GitHubAppInstallationModel(
        installationId: 2,
        status: GitHubAppInstallationStatus.pendingNewPermissions,
      ),
    );
    await tester.pumpWidget(
      _scope(repo, const GitHubAppStatusCard(workspaceId: 'ws')),
    );
    await tester.pumpAndSettle();

    expect(find.text('New GitHub permissions required'), findsOneWidget);
    expect(find.text('Accept permissions on GitHub'), findsOneWidget);
  });

  testWidgets('suspended installation keeps refresh and hides connect', (
    tester,
  ) async {
    final repo = _ConfigurableRepo(
      installation: const GitHubAppInstallationModel(
        installationId: 3,
        status: GitHubAppInstallationStatus.suspended,
      ),
    );
    await tester.pumpWidget(
      _scope(repo, const GitHubAppStatusCard(workspaceId: 'ws')),
    );
    await tester.pumpAndSettle();

    expect(find.text('GitHub App suspended'), findsOneWidget);
    expect(find.text('Connect GitHub App'), findsNothing);
    expect(find.text('Refresh status'), findsOneWidget);
  });

  testWidgets('awaiting install shows finishing setup hint', (tester) async {
    final repo = _ConfigurableRepo(
      installation: const GitHubAppInstallationModel(),
    );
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
          githubAppAwaitingInstallProvider.overrideWith(_AlwaysAwaiting.new),
        ],
        child: const MaterialApp(
          home: Scaffold(body: GitHubAppStatusCard(workspaceId: 'ws')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Finish install on GitHub'), findsOneWidget);
  });

  testWidgets('narrow width lays out connect actions', (tester) async {
    final repo = _ConfigurableRepo(
      installation: const GitHubAppInstallationModel(),
    );
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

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
            body: Center(
              child: SizedBox(
                width: 360,
                child: const GitHubAppStatusCard(workspaceId: 'ws'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(PrimaryButton, 'Connect'), findsOneWidget);
    expect(find.text('Refresh status'), findsOneWidget);
  });
}

import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/github_app/data/model/github_app_installation_model.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/domain/repository/github_app_repository.dart';
import 'package:dev_hub/features/github_app/domain/usecases/github_app_usecases.dart';
import 'package:dev_hub/features/github_app/presentation/providers/github_app_providers.dart';
import 'package:dev_hub/features/github_app/presentation/widgets/github_app_install_banner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:material_ui/material_ui.dart';

class _BannerRepo implements GitHubAppRepository {
  _BannerRepo(this.installation);

  final GitHubAppInstallationEntity installation;
  int refreshCalls = 0;

  @override
  Stream<GitHubAppInstallationEntity> watchInstallation(String workspaceId) =>
      Stream.value(installation);

  @override
  Future<Either<Failure, String>> prepareInstallUrl(String workspaceId) async =>
      right('https://github.com/apps/dev-hub/installations/new');

  @override
  Future<Either<Failure, GitHubAppInstallationEntity>> refreshInstallation(
    String workspaceId,
  ) async {
    refreshCalls += 1;
    return right(installation);
  }

  @override
  Future<Either<Failure, int>> syncTeam({
    required String workspaceId,
    required String teamId,
  }) async => right(0);
}

Future<void> _pumpBanner(
  WidgetTester tester, {
  required _BannerRepo repo,
  required bool canManage,
}) async {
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
      child: MaterialApp(
        home: Scaffold(
          body: GitHubAppInstallBanner(
            workspaceId: 'ws-1',
            repositoryName: 'acme/app',
            canManage: canManage,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('banner says the GitHub App is installed on the repository', (
    tester,
  ) async {
    final repo = _BannerRepo(
      const GitHubAppInstallationModel(
        installationId: 1,
        accountLogin: 'acme',
        status: GitHubAppInstallationStatus.active,
        repositorySelection: 'selected',
        accessibleRepositories: [
          GitHubAccessibleRepository(id: 9, fullName: 'acme/app', name: 'app'),
        ],
      ),
    );
    await _pumpBanner(tester, repo: repo, canManage: true);

    expect(find.text('GitHub App is installed on acme/app.'), findsOneWidget);
    expect(find.byKey(const Key('github-app-refresh-status')), findsOneWidget);
    expect(find.byKey(const Key('github-app-banner-connect')), findsNothing);
  });

  testWidgets('banner says the GitHub App is not installed on the repository', (
    tester,
  ) async {
    final repo = _BannerRepo(const GitHubAppInstallationModel());
    await _pumpBanner(tester, repo: repo, canManage: false);

    expect(
      find.text('GitHub App is not installed on acme/app.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('github-app-banner-connect')), findsNothing);
  });

  testWidgets('admin sees Connect only when the repository is not installed', (
    tester,
  ) async {
    final repo = _BannerRepo(const GitHubAppInstallationModel());
    await _pumpBanner(tester, repo: repo, canManage: true);

    expect(find.byKey(const Key('github-app-banner-connect')), findsOneWidget);
  });

  testWidgets('refresh icon rechecks GitHub App status', (tester) async {
    final repo = _BannerRepo(
      const GitHubAppInstallationModel(
        installationId: 1,
        status: GitHubAppInstallationStatus.active,
        repositorySelection: 'all',
      ),
    );
    await _pumpBanner(tester, repo: repo, canManage: false);

    await tester.tap(find.byKey(const Key('github-app-refresh-status')));
    await tester.pumpAndSettle();

    expect(repo.refreshCalls, 1);
    expect(find.text('GitHub App status refreshed'), findsOneWidget);
  });

  testWidgets('active install without this repository is not installed', (
    tester,
  ) async {
    final repo = _BannerRepo(
      const GitHubAppInstallationModel(
        installationId: 1,
        status: GitHubAppInstallationStatus.active,
        repositorySelection: 'selected',
        accessibleRepositories: [
          GitHubAccessibleRepository(
            id: 2,
            fullName: 'acme/other',
            name: 'other',
          ),
        ],
      ),
    );
    await _pumpBanner(tester, repo: repo, canManage: true);

    expect(
      find.text('GitHub App is not installed on acme/app.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('github-app-banner-connect')), findsOneWidget);
  });
}

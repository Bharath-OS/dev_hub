import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/github_app/data/model/github_app_installation_model.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/domain/repository/github_app_repository.dart';
import 'package:dev_hub/features/github_app/domain/usecases/github_app_usecases.dart';
import 'package:dev_hub/features/github_app/presentation/providers/github_app_providers.dart';
import 'package:dev_hub/features/github_app/presentation/widgets/github_app_feature_entries.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class _Repo implements GitHubAppRepository {
  @override
  Stream<GitHubAppInstallationEntity> watchInstallation(String workspaceId) =>
      Stream.value(
        const GitHubAppInstallationModel(
          installationId: 1,
          accountLogin: 'acme',
          status: GitHubAppInstallationStatus.active,
          repositorySelection: 'all',
        ),
      );

  @override
  Future<Either<Failure, String>> prepareInstallUrl(String workspaceId) async =>
      right('');

  @override
  Future<Either<Failure, GitHubAppInstallationEntity>> refreshInstallation(
    String workspaceId,
  ) async =>
      right(const GitHubAppInstallationModel());

  @override
  Future<Either<Failure, int>> syncTeam({
    required String workspaceId,
    required String teamId,
  }) async =>
      right(0);
}

TeamModel _team() => TeamModel(
      id: 7,
      workspaceId: 'ws-1',
      orgName: 'acme',
      name: 'Platform',
      description: '',
      avatarUrl: '',
      githubTeamSlug: 'platform',
      githubRepoName: 'app',
      githubRepoFullName: 'acme/app',
      githubRepoId: 9,
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
      membersIds: const ['1'],
      teamLeadIds: const ['1'],
      privacy: 'closed',
      permission: 'push',
      memberCount: 1,
      repoCount: 1,
      githubRepoConnectionStatus: GitHubRepoConnectionStatus.connected,
    );

List<Override> _overrides(_Repo repo) => [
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
    ];

GoRouter _router(Widget home) {
  return GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(
        path: '/home',
        builder: (_, _) => Scaffold(body: home),
      ),
      GoRoute(
        path: '/workspaces/:workspaceId/github-app',
        builder: (_, _) => const Scaffold(body: Text('github-app-screen')),
      ),
      GoRoute(
        path: '/workspaces/:workspaceId/teams/:teamId/tasks',
        builder: (_, _) => const Scaffold(body: Text('issues-tasks-screen')),
      ),
      GoRoute(
        path: '/workspaces/:workspaceId/teams/:teamId/chat',
        builder: (_, _) => const Scaffold(body: Text('pr-chat-screen')),
      ),
    ],
  );
}

void main() {
  testWidgets('workspace GitHub App entry shows icon+label and navigates', (
    tester,
  ) async {
    final repo = _Repo();
    final router = _router(const GitHubAppConnectEntry(workspaceId: 'ws-1'));
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: _overrides(repo),
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('GitHub App'), findsOneWidget);
    expect(find.byIcon(Icons.hub_outlined), findsOneWidget);
    expect(
      AppRoutePaths.workspaceGitHubApp('ws-1'),
      '/workspaces/ws-1/github-app',
    );

    await tester.tap(find.text('GitHub App'));
    await tester.pumpAndSettle();
    expect(find.text('github-app-screen'), findsOneWidget);
  });

  testWidgets('repo link entry shows icon+label and opens GitHub App', (
    tester,
  ) async {
    final repo = _Repo();
    final router = _router(GitHubRepoLinkEntry(team: _team()));
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: _overrides(repo),
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Linked repository'), findsOneWidget);
    expect(find.byIcon(Icons.link_outlined), findsOneWidget);
    expect(find.textContaining('acme/app'), findsOneWidget);

    await tester.tap(find.text('Linked repository'));
    await tester.pumpAndSettle();
    expect(find.text('github-app-screen'), findsOneWidget);
  });

  testWidgets('issues entry shows icon+label and opens team tasks', (
    tester,
  ) async {
    final repo = _Repo();
    final router = _router(
      GitHubIssuesEntry(team: _team(), githubUsername: 'sam'),
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: _overrides(repo),
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Issues & tasks'), findsOneWidget);
    expect(find.byIcon(Icons.checklist_outlined), findsOneWidget);

    await tester.tap(find.text('Issues & tasks'));
    await tester.pumpAndSettle();
    expect(find.text('issues-tasks-screen'), findsOneWidget);
  });

  testWidgets('pull requests entry shows icon+label and opens team chat', (
    tester,
  ) async {
    final repo = _Repo();
    final router = _router(GitHubPullRequestsEntry(team: _team()));
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: _overrides(repo),
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pull requests'), findsOneWidget);
    expect(find.byIcon(Icons.merge_outlined), findsOneWidget);

    await tester.tap(find.text('Pull requests'));
    await tester.pumpAndSettle();
    expect(find.text('pr-chat-screen'), findsOneWidget);
  });

  testWidgets('team shortcuts section exposes all four labeled entries', (
    tester,
  ) async {
    final repo = _Repo();
    final router = _router(
      GitHubTeamFeatureShortcuts(team: _team(), githubUsername: 'sam'),
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: _overrides(repo),
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('GitHub'), findsOneWidget);
    expect(find.text('GitHub App'), findsOneWidget);
    expect(find.text('Linked repository'), findsOneWidget);
    expect(find.text('Issues & tasks'), findsOneWidget);
    expect(find.text('Pull requests'), findsOneWidget);
  });
}

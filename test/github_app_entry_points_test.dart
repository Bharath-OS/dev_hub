import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/presentation/widgets/github_app_feature_entries.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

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
  testWidgets(
    'repo link entry shows the repository and does not open GitHub App',
    (tester) async {
      final router = _router(GitHubRepoLinkEntry(team: _team()));
      addTearDown(router.dispose);

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      expect(find.text('Linked repository'), findsOneWidget);
      expect(find.byIcon(Icons.link_outlined), findsOneWidget);
      expect(find.textContaining('acme/app'), findsOneWidget);

      await tester.tap(find.text('Linked repository'));
      await tester.pumpAndSettle();
      expect(find.text('github-app-screen'), findsNothing);
      expect(find.text('Linked repository'), findsOneWidget);
    },
  );

  testWidgets('issues entry shows icon+label and opens team tasks', (
    tester,
  ) async {
    final router = _router(
      GitHubIssuesEntry(team: _team(), githubUsername: 'sam'),
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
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
    final router = _router(GitHubPullRequestsEntry(team: _team()));
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.text('Pull requests'), findsOneWidget);
    expect(find.byIcon(Icons.merge_type_outlined), findsOneWidget);

    await tester.tap(find.text('Pull requests'));
    await tester.pumpAndSettle();
    expect(find.text('pr-chat-screen'), findsOneWidget);
  });

  testWidgets('team shortcuts section omits the GitHub App entry', (
    tester,
  ) async {
    final router = _router(
      GitHubTeamFeatureShortcuts(team: _team(), githubUsername: 'sam'),
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.text('GitHub'), findsOneWidget);
    expect(find.text('GitHub App'), findsNothing);
    expect(find.text('Linked repository'), findsOneWidget);
    expect(find.text('Issues & tasks'), findsOneWidget);
    expect(find.text('Pull requests'), findsOneWidget);
  });
}

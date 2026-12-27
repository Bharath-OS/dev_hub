import 'package:dev_hub/core/routing/app_route_paths.dart';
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
  createdAt: DateTime.utc(2026),
  updatedAt: DateTime.utc(2026),
  membersIds: const ['1'],
  teamLeadIds: const ['1'],
  privacy: 'closed',
  permission: 'push',
  memberCount: 1,
  repoCount: 1,
);

/// Mirrors production: workspace destinations are top-level siblings so push
/// stacks (Team Info → Pull requests → Back returns to Team Info).
GoRouter _stackRouter() {
  final rootKey = GlobalKey<NavigatorState>();
  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: '/workspaces/ws-1/teams/7/info',
    routes: [
      GoRoute(
        path: '/workspaces/:workspaceId',
        parentNavigatorKey: rootKey,
        builder: (_, _) => const Scaffold(body: Text('workspace-hub')),
      ),
      GoRoute(
        path: '/workspaces/:workspaceId/teams/:teamId/info',
        parentNavigatorKey: rootKey,
        builder: (_, _) => Scaffold(
          appBar: AppBar(title: const Text('Team Details')),
          body: GitHubPullRequestsEntry(team: _team()),
        ),
      ),
      GoRoute(
        path: '/workspaces/:workspaceId/teams/:teamId/chat',
        parentNavigatorKey: rootKey,
        builder: (_, _) => Scaffold(
          appBar: AppBar(
            leading: BackButton(
              onPressed: () => rootKey.currentState?.maybePop(),
            ),
            title: const Text('Team Chat'),
          ),
          body: const Text('pr-chat-screen'),
        ),
      ),
      GoRoute(
        path: '/workspaces/:workspaceId/teams/:teamId/tasks',
        parentNavigatorKey: rootKey,
        builder: (_, _) => const Scaffold(body: Text('issues-tasks-screen')),
      ),
      GoRoute(
        path: '/workspaces/:workspaceId/github-app',
        parentNavigatorKey: rootKey,
        builder: (_, _) => const Scaffold(body: Text('github-app-screen')),
      ),
    ],
  );
}

void main() {
  testWidgets('Pull requests push stacks; Back returns to Team Details', (
    tester,
  ) async {
    final router = _stackRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('Team Details'), findsOneWidget);
    expect(
      AppRoutePaths.teamChat(workspaceId: 'ws-1', teamId: '7'),
      '/workspaces/ws-1/teams/7/chat',
    );

    await tester.tap(find.text('Pull requests'));
    await tester.pumpAndSettle();
    expect(find.text('pr-chat-screen'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Team Details'), findsOneWidget);
    expect(find.text('pr-chat-screen'), findsNothing);
  });
}

import 'package:dev_hub/core/routing/app_route_extras.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Guards deep-link / path stability for sibling feature PRs and this branch.
void main() {
  group('AppRoutePaths stability', () {
    test('keeps subscription and stakeholders deep-link paths', () {
      expect(AppRoutePaths.subscriptionManage, '/home/profile/subscription');
      expect(AppRoutePaths.homeProfile, '/home/profile');
      expect(
        AppRoutePaths.workspaceStakeholders('ws-1'),
        '/workspaces/ws-1/stakeholders',
      );
      expect(
        AppRoutePaths.workspaceMilestones('ws-1'),
        '/workspaces/ws-1/milestones',
      );
      expect(
        AppRoutePaths.teamTasks(workspaceId: 'ws-1', teamId: '42'),
        '/workspaces/ws-1/teams/42/tasks',
      );
    });

    test('TeamScopedRouteExtra defaults initialBoardView to false', () {
      final team = TeamModel(
        id: 42,
        workspaceId: 'ws-1',
        orgName: 'acme',
        name: 'Platform',
        description: '',
        avatarUrl: '',
        githubTeamSlug: 'platform',
        githubRepoName: 'dev-hub',
        githubRepoFullName: 'acme/dev-hub',
        createdAt: DateTime.utc(2026, 1, 1),
        updatedAt: DateTime.utc(2026, 1, 1),
        membersIds: const ['1'],
        teamLeadIds: const ['1'],
        privacy: 'closed',
        permission: 'push',
        memberCount: 1,
        repoCount: 1,
      );
      final extra = TeamScopedRouteExtra(team: team);
      expect(extra.initialBoardView, isFalse);
      expect(
        TeamScopedRouteExtra(
          team: team,
          initialBoardView: true,
        ).initialBoardView,
        isTrue,
      );
    });
  });

  testWidgets('GoRouter still matches subscription and stakeholders paths', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: AppRoutePaths.homeWorkspaces,
      routes: [
        GoRoute(
          path: AppRoutePaths.homeWorkspaces,
          builder: (_, _) => const Scaffold(body: Text('home')),
        ),
        GoRoute(
          path: AppRoutePaths.subscriptionManage,
          builder: (_, _) => const Scaffold(body: Text('subscription')),
        ),
        GoRoute(
          path: '/workspaces/:workspaceId/stakeholders',
          builder: (_, state) => Scaffold(
            body: Text('stakeholders-${state.pathParameters['workspaceId']}'),
          ),
        ),
        GoRoute(
          path: '/workspaces/:workspaceId/teams/:teamId/tasks',
          builder: (_, state) => Scaffold(
            body: Text(
              'tasks-${state.pathParameters['workspaceId']}-'
              '${state.pathParameters['teamId']}',
            ),
          ),
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    router.go(AppRoutePaths.subscriptionManage);
    await tester.pumpAndSettle();
    expect(find.text('subscription'), findsOneWidget);

    router.go(AppRoutePaths.workspaceStakeholders('ws-9'));
    await tester.pumpAndSettle();
    expect(find.text('stakeholders-ws-9'), findsOneWidget);

    router.go(AppRoutePaths.teamTasks(workspaceId: 'ws-9', teamId: '7'));
    await tester.pumpAndSettle();
    expect(find.text('tasks-ws-9-7'), findsOneWidget);

    router.dispose();
  });
}

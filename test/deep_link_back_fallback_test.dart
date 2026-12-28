import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

GoRouter _router({required String initialLocation}) {
  final rootKey = GlobalKey<NavigatorState>();
  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: AppRoutePaths.homeWorkspaces,
        parentNavigatorKey: rootKey,
        builder: (_, _) => const Scaffold(body: Text('home-workspaces')),
      ),
      GoRoute(
        path: '/workspaces/:workspaceId',
        parentNavigatorKey: rootKey,
        builder: (context, state) => Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => context.popOrGo(AppRoutePaths.homeWorkspaces),
            ),
            title: const Text('Workspace'),
          ),
          body: Text('workspace-${state.pathParameters['workspaceId']}'),
        ),
      ),
      GoRoute(
        path: '/workspaces/:workspaceId/missing',
        parentNavigatorKey: rootKey,
        builder: (context, _) => Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => context.popOrGo(AppRoutePaths.homeWorkspaces),
            ),
            title: const Text('Workspace'),
          ),
          body: const Text('workspace-not-found'),
        ),
      ),
      GoRoute(
        path: '/workspaces/:workspaceId/info',
        parentNavigatorKey: rootKey,
        builder: (context, state) {
          final workspaceId = state.pathParameters['workspaceId']!;
          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () =>
                    context.popOrGo(AppRoutePaths.workspace(workspaceId)),
              ),
              title: const Text('Workspace info'),
            ),
            body: const Text('workspace-info'),
          );
        },
      ),
      GoRoute(
        path: '/workspaces/:workspaceId/milestones',
        parentNavigatorKey: rootKey,
        builder: (context, state) {
          final workspaceId = state.pathParameters['workspaceId']!;
          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () =>
                    context.popOrGo(AppRoutePaths.workspace(workspaceId)),
              ),
              title: const Text('Milestones'),
            ),
            body: const Text('milestones'),
          );
        },
      ),
      GoRoute(
        path: '/workspaces/:workspaceId/stakeholders',
        parentNavigatorKey: rootKey,
        builder: (context, state) {
          final workspaceId = state.pathParameters['workspaceId']!;
          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () =>
                    context.popOrGo(AppRoutePaths.workspace(workspaceId)),
              ),
              title: const Text('Stakeholders'),
            ),
            body: const Text('stakeholders'),
          );
        },
      ),
      GoRoute(
        path: '/workspaces/:workspaceId/teams/:teamId/info',
        parentNavigatorKey: rootKey,
        builder: (context, state) {
          final workspaceId = state.pathParameters['workspaceId']!;
          final teamId = state.pathParameters['teamId']!;
          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => context.popOrGo(
                  AppRoutePaths.teamChat(
                    workspaceId: workspaceId,
                    teamId: teamId,
                  ),
                ),
              ),
              title: const Text('Team Details'),
            ),
            body: const Text('team-info'),
          );
        },
      ),
      GoRoute(
        path: '/workspaces/:workspaceId/teams/:teamId/chat',
        parentNavigatorKey: rootKey,
        builder: (_, _) => const Scaffold(body: Text('team-chat')),
      ),
    ],
  );
}

Future<void> _expectBackToWorkspace(
  WidgetTester tester, {
  required String initialLocation,
  required String bodyText,
}) async {
  final router = _router(initialLocation: initialLocation);
  addTearDown(router.dispose);

  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  await tester.pumpAndSettle();
  expect(find.text(bodyText), findsOneWidget);
  expect(router.canPop(), isFalse);

  await tester.tap(find.byIcon(Icons.arrow_back));
  await tester.pumpAndSettle();
  expect(find.text('workspace-ws-1'), findsOneWidget);
}

void main() {
  testWidgets(
    'deep-linked team info Back falls back to chat when canPop is false',
    (tester) async {
      final router = _router(initialLocation: '/workspaces/ws-1/teams/7/info');
      addTearDown(router.dispose);

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      expect(find.text('team-info'), findsOneWidget);
      expect(router.canPop(), isFalse);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(find.text('team-chat'), findsOneWidget);
    },
  );

  testWidgets('deep-linked workspace info Back goes to workspace', (
    tester,
  ) async {
    await _expectBackToWorkspace(
      tester,
      initialLocation: '/workspaces/ws-1/info',
      bodyText: 'workspace-info',
    );
  });

  testWidgets('deep-linked milestones Back goes to workspace', (tester) async {
    await _expectBackToWorkspace(
      tester,
      initialLocation: '/workspaces/ws-1/milestones',
      bodyText: 'milestones',
    );
  });

  testWidgets('deep-linked stakeholders Back goes to workspace', (
    tester,
  ) async {
    await _expectBackToWorkspace(
      tester,
      initialLocation: '/workspaces/ws-1/stakeholders',
      bodyText: 'stakeholders',
    );
  });

  testWidgets(
    'deep-linked workspace error/not-found Back goes to home workspaces',
    (tester) async {
      final router = _router(initialLocation: '/workspaces/ws-1/missing');
      addTearDown(router.dispose);

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      expect(find.text('workspace-not-found'), findsOneWidget);
      expect(router.canPop(), isFalse);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(find.text('home-workspaces'), findsOneWidget);
    },
  );
}

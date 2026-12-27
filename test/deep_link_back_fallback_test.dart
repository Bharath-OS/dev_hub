import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'deep-linked nested route Back falls back to parent when canPop is false',
    (tester) async {
      final rootKey = GlobalKey<NavigatorState>();
      final router = GoRouter(
        navigatorKey: rootKey,
        initialLocation: '/workspaces/ws-1/teams/7/info',
        routes: [
          GoRoute(
            path: '/workspaces/:workspaceId',
            parentNavigatorKey: rootKey,
            builder: (_, state) => Scaffold(
              appBar: AppBar(title: const Text('Workspace')),
              body: Text('workspace-${state.pathParameters['workspaceId']}'),
            ),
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
}

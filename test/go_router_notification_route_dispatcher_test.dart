import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/notifications/domain/notification_route_intent.dart';
import 'package:dev_hub/features/notifications/presentation/go_router_notification_route_dispatcher.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../integration_test/helpers/fake_notification_deep_link_resolver.dart';

void main() {
  testWidgets('suppresses incoming push when already in a call', (tester) async {
    final router = GoRouter(
      initialLocation: AppRoutePaths.homeWorkspaces,
      routes: [
        GoRoute(
          path: AppRoutePaths.homeWorkspaces,
          builder: (_, _) => const Scaffold(body: Text('home')),
        ),
        GoRoute(
          path: AppRoutePaths.callIncoming,
          builder: (_, _) => const Scaffold(body: Text('incoming')),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    await GoRouterNotificationRouteDispatcher(
      router: router,
      resolver: FakeNotificationDeepLinkResolver(),
      firebaseUid: 'uid-1',
      shouldSuppressIncoming: (_) => true,
    ).dispatch(
      const IncomingCallNotificationIntent(
        workspaceId: 'ws',
        teamId: '1',
        callId: 'call-dup',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('incoming'), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets(
    'dispatch completes after pushing team chat (does not wait for pop)',
    (tester) async {
      const ws = 'ws-1';
      const teamId = '42';
      final router = GoRouter(
        initialLocation: AppRoutePaths.homeWorkspaces,
        routes: [
          GoRoute(
            path: AppRoutePaths.homeWorkspaces,
            builder: (_, _) => const Scaffold(body: Text('home')),
          ),
          GoRoute(
            path: '/workspaces/:workspaceId/teams/:teamId/chat',
            builder: (_, state) =>
                Scaffold(body: Text('chat:${state.pathParameters['teamId']}')),
          ),
        ],
      );
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));

      var completed = false;
      GoRouterNotificationRouteDispatcher(
            router: router,
            resolver: FakeNotificationDeepLinkResolver(),
            firebaseUid: 'uid-1',
          )
          .dispatch(
            const ChatNotificationIntent(workspaceId: ws, teamId: teamId),
          )
          .then((_) => completed = true);

      await tester.pumpAndSettle();

      expect(find.text('chat:42'), findsOneWidget);
      expect(completed, isTrue);
    },
  );
}

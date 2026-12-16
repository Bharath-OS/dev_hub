import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/notifications/domain/notification_payload_parser.dart';
import 'package:dev_hub/features/notifications/domain/notification_route_intent.dart';
import 'package:dev_hub/features/notifications/presentation/go_router_notification_route_dispatcher.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_notification_deep_link_resolver.dart';
import 'helpers/test_fixtures.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  ensureFirebaseCoreMocks();

  testWidgets('chat notification payload routes to team chat via go_router', (
    tester,
  ) async {
    final ws = IntegrationFixtures.workspaceId;
    final teamId = IntegrationFixtures.teamId.toString();
    final chatPath =
        AppRoutePaths.teamChat(workspaceId: ws, teamId: teamId);

    late GoRouter router;
    router = GoRouter(
      initialLocation: AppRoutePaths.homeWorkspaces,
      routes: [
        GoRoute(
          path: AppRoutePaths.homeWorkspaces,
          builder: (_, _) => const Scaffold(body: Text('home')),
        ),
        GoRoute(
          path: '/workspaces/:workspaceId/teams/:teamId/chat',
          builder: (context, state) => Scaffold(
            body: Text(
              'chat:${state.pathParameters['workspaceId']}:${state.pathParameters['teamId']}',
            ),
          ),
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();

    final parser = const NotificationPayloadParser();
    final intent = parser.parse({
      'type': 'chat_message',
      'workspaceId': ws,
      'teamId': teamId,
    });
    expect(intent, isA<ChatNotificationIntent>());

    await GoRouterNotificationRouteDispatcher(
      router: router,
      resolver: FakeNotificationDeepLinkResolver(),
      firebaseUid: 'uid-integration',
    ).dispatch(intent!);

    await tester.pumpAndSettle();

    expect(find.text('chat:$ws:$teamId'), findsOneWidget);
    expect(router.state.uri.path, chatPath);
  });
}
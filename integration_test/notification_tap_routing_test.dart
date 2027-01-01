import 'package:dev_hub/core/routing/app_route_extras.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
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

  testWidgets('chat notification payload routes to team chat via go_router', (
    tester,
  ) async {
    final ws = IntegrationFixtures.workspaceId;
    final teamId = IntegrationFixtures.teamId.toString();
    final chatPath = AppRoutePaths.teamChat(workspaceId: ws, teamId: teamId);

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
      resolver: FakeNotificationDeepLinkResolver(
        stubTeam: IntegrationFixtures.team(),
      ),
      firebaseUid: 'uid-integration',
    ).dispatch(intent!);

    await tester.pumpAndSettle();

    expect(find.text('chat:$ws:$teamId'), findsOneWidget);
    expect(router.state.uri.path, chatPath);
  });

  testWidgets('task_completed opens chat then task detail when stubs exist', (
    tester,
  ) async {
    final ws = IntegrationFixtures.workspaceId;
    final teamId = IntegrationFixtures.teamId.toString();
    const taskId = 'issue-42';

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
        GoRoute(
          path: '/workspaces/:workspaceId/teams/:teamId/tasks/:taskId',
          builder: (_, state) =>
              Scaffold(body: Text('task:${state.pathParameters['taskId']}')),
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();

    final intent = const NotificationPayloadParser().parse({
      'type': 'task_completed',
      'workspaceId': ws,
      'teamId': teamId,
      'taskId': taskId,
    });

    await GoRouterNotificationRouteDispatcher(
      router: router,
      resolver: FakeNotificationDeepLinkResolver(
        stubTask: IntegrationFixtures.task(id: taskId),
        stubTeam: IntegrationFixtures.team(),
      ),
      firebaseUid: 'uid-integration',
    ).dispatch(intent!);
    await tester.pumpAndSettle();

    expect(find.text('task:$taskId'), findsOneWidget);
  });

  testWidgets('incoming_call routes to incoming screen when call resolves', (
    tester,
  ) async {
    final ws = IntegrationFixtures.workspaceId;
    final teamId = IntegrationFixtures.teamId.toString();
    const callId = 'call-ring-1';

    final router = GoRouter(
      initialLocation: AppRoutePaths.homeWorkspaces,
      routes: [
        GoRoute(
          path: AppRoutePaths.homeWorkspaces,
          builder: (_, _) => const Scaffold(body: Text('home')),
        ),
        GoRoute(
          path: AppRoutePaths.callIncoming,
          builder: (_, state) {
            final extra = state.extra! as CallRouteExtra;
            return Scaffold(body: Text('incoming:${extra.call.id}'));
          },
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();

    final call = TeamCallEntity(
      id: callId,
      workspaceId: ws,
      teamId: teamId,
      channelName: 'ch',
      callerUid: 'a',
      callerName: 'Alex',
      calleeUid: 'b',
      calleeName: 'Me',
      mediaType: CallMediaType.voice,
      status: TeamCallStatus.ringing,
      createdAt: DateTime.utc(2026, 1, 1),
    );

    final intent = const NotificationPayloadParser().parse({
      'type': 'incoming_call',
      'workspaceId': ws,
      'teamId': teamId,
      'callId': callId,
    });

    await GoRouterNotificationRouteDispatcher(
      router: router,
      resolver: FakeNotificationDeepLinkResolver(stubCall: call),
      firebaseUid: 'b',
    ).dispatch(intent!);
    await tester.pumpAndSettle();

    expect(find.text('incoming:$callId'), findsOneWidget);
  });
}

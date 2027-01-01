import 'dart:async';

import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/milestone/domain/entity/milestone_entity.dart';
import 'package:dev_hub/features/notifications/domain/notification_deep_link_resolver.dart';
import 'package:dev_hub/features/notifications/domain/notification_route_intent.dart';
import 'package:dev_hub/features/notifications/presentation/go_router_notification_route_dispatcher.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../integration_test/helpers/fake_notification_deep_link_resolver.dart';

class _DelayedCallResolver implements NotificationDeepLinkResolver {
  _DelayedCallResolver({required this.onLoad});

  final Future<TeamCallEntity?> Function() onLoad;

  @override
  Future<TeamCallEntity?> loadCall({
    required String workspaceId,
    required String teamId,
    required String callId,
  }) => onLoad();

  @override
  Future<WorkspaceEntity?> loadWorkspace(String workspaceId) async => null;

  @override
  Future<TeamEntity?> loadTeam({
    required String workspaceId,
    required String teamId,
  }) async => null;

  @override
  Future<TasksEntity?> loadTask({
    required String workspaceId,
    required String teamId,
    required String taskId,
  }) async => null;

  @override
  Future<MilestoneEntity?> loadMilestone({
    required String workspaceId,
    required String milestoneId,
  }) async => null;
}

void main() {
  testWidgets('claims callId for occupation before awaiting call load', (
    tester,
  ) async {
    final claimed = <String>[];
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

    final loadStarted = Completer<void>();
    final releaseLoad = Completer<TeamCallEntity?>();
    final dispatchFuture =
        GoRouterNotificationRouteDispatcher(
          router: router,
          resolver: _DelayedCallResolver(
            onLoad: () {
              loadStarted.complete();
              return releaseLoad.future;
            },
          ),
          firebaseUid: 'uid-1',
          onIncomingCallClaimed: claimed.add,
        ).dispatch(
          const IncomingCallNotificationIntent(
            workspaceId: 'ws',
            teamId: '1',
            callId: 'call-claim',
          ),
        );

    await loadStarted.future;
    // Claim must happen before load resolves.
    expect(claimed, ['call-claim']);

    releaseLoad.complete(
      TeamCallEntity(
        id: 'call-claim',
        workspaceId: 'ws',
        teamId: '1',
        channelName: 'ch',
        callerUid: 'caller',
        callerName: 'Caller',
        calleeUid: 'uid-1',
        calleeName: 'You',
        mediaType: CallMediaType.voice,
        status: TeamCallStatus.ringing,
        createdAt: DateTime.utc(2026, 6, 1),
      ),
    );
    await dispatchFuture;
    await tester.pumpAndSettle();
    expect(find.text('incoming'), findsOneWidget);
  });

  testWidgets('releases claim and reports ended when call doc is missing', (
    tester,
  ) async {
    final claimed = <String>[];
    final released = <String>[];
    var missing = false;
    final router = GoRouter(
      initialLocation: AppRoutePaths.homeWorkspaces,
      routes: [
        GoRoute(
          path: AppRoutePaths.homeWorkspaces,
          builder: (_, _) => const Scaffold(body: Text('home')),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    await GoRouterNotificationRouteDispatcher(
      router: router,
      resolver: _DelayedCallResolver(onLoad: () async => null),
      firebaseUid: 'uid-1',
      onIncomingCallClaimed: claimed.add,
      onIncomingCallClaimReleased: released.add,
      onIncomingCallMissing: () => missing = true,
    ).dispatch(
      const IncomingCallNotificationIntent(
        workspaceId: 'ws',
        teamId: '1',
        callId: 'call-gone',
      ),
    );

    expect(claimed, ['call-gone']);
    expect(released, ['call-gone']);
    expect(missing, isTrue);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('releases claim and reports error when call load throws', (
    tester,
  ) async {
    final claimed = <String>[];
    final released = <String>[];
    Object? failed;
    final router = GoRouter(
      initialLocation: AppRoutePaths.homeWorkspaces,
      routes: [
        GoRoute(
          path: AppRoutePaths.homeWorkspaces,
          builder: (_, _) => const Scaffold(body: Text('home')),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    await GoRouterNotificationRouteDispatcher(
      router: router,
      resolver: _DelayedCallResolver(
        onLoad: () async => throw StateError('firestore unavailable'),
      ),
      firebaseUid: 'uid-1',
      onIncomingCallClaimed: claimed.add,
      onIncomingCallClaimReleased: released.add,
      onIncomingCallOpenFailed: (e) => failed = e,
    ).dispatch(
      const IncomingCallNotificationIntent(
        workspaceId: 'ws',
        teamId: '1',
        callId: 'call-fail',
      ),
    );

    expect(claimed, ['call-fail']);
    expect(released, ['call-fail']);
    expect(failed, isA<StateError>());
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('suppresses incoming push when already in a call', (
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
            resolver: FakeNotificationDeepLinkResolver(
              stubTeam: TeamModel(
                id: 42,
                workspaceId: ws,
                orgName: 'acme',
                name: 'Platform',
                description: '',
                avatarUrl: '',
                githubTeamSlug: 'platform',
                githubRepoName: 'app',
                githubRepoFullName: 'acme/app',
                createdAt: DateTime.utc(2026, 1, 1),
                updatedAt: DateTime.utc(2026, 1, 1),
                membersIds: const [],
                teamLeadIds: const [],
                privacy: 'secret',
                permission: 'push',
                memberCount: 1,
                repoCount: 1,
              ),
            ),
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

  testWidgets('missing team stays put and reports the missing target', (
    tester,
  ) async {
    String? missing;
    final router = GoRouter(
      initialLocation: AppRoutePaths.homeWorkspaces,
      routes: [
        GoRoute(
          path: AppRoutePaths.homeWorkspaces,
          builder: (_, _) => const Scaffold(body: Text('home')),
        ),
        GoRoute(
          path: '/workspaces/:workspaceId/teams/:teamId/chat',
          builder: (_, _) => const Scaffold(body: Text('chat')),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    await GoRouterNotificationRouteDispatcher(
      router: router,
      resolver: FakeNotificationDeepLinkResolver(),
      firebaseUid: 'uid-1',
      onMissingTarget: (message) => missing = message,
    ).dispatch(const ChatNotificationIntent(workspaceId: 'ws-1', teamId: '42'));
    await tester.pumpAndSettle();

    expect(missing, 'That team chat is no longer available.');
    expect(find.text('home'), findsOneWidget);
    expect(find.text('chat'), findsNothing);
  });

  testWidgets('workspace invitation falls back to workspaces home', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/splash',
      routes: [
        GoRoute(
          path: '/splash',
          builder: (_, _) => const Scaffold(body: Text('splash')),
        ),
        GoRoute(
          path: AppRoutePaths.homeWorkspaces,
          builder: (_, _) => const Scaffold(body: Text('workspaces')),
        ),
        GoRoute(
          path: '/workspaces/:workspaceId',
          builder: (_, _) => const Scaffold(body: Text('workspace')),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    await GoRouterNotificationRouteDispatcher(
      router: router,
      resolver: FakeNotificationDeepLinkResolver(),
      firebaseUid: 'uid-1',
    ).dispatch(
      const WorkspaceInvitationNotificationIntent(
        workspaceId: 'ws-missing',
        invitationId: 'inv-1',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('workspaces'), findsOneWidget);
  });

  testWidgets('milestone completion opens the workspace milestones screen', (
    tester,
  ) async {
    final workspace = WorkspaceEntity(
      name: 'Acme',
      id: 'ws-1',
      orgId: 'org',
      githubOrgLogin: 'acme',
      repositoryName: 'app',
      adminId: '1',
    );
    final milestone = MilestoneEntity(
      id: 'ms-1',
      workspaceId: 'ws-1',
      title: 'Launch week',
      description: '',
      state: 'closed',
      openIssueCount: 0,
      closedIssueCount: 2,
      owner: 'acme',
      repo: 'app',
      createdBy: 'ada',
      createdAt: DateTime.utc(2027, 1, 1),
      updatedAt: DateTime.utc(2027, 1, 1),
    );
    final router = GoRouter(
      initialLocation: AppRoutePaths.homeWorkspaces,
      routes: [
        GoRoute(
          path: AppRoutePaths.homeWorkspaces,
          builder: (_, _) => const Scaffold(body: Text('home')),
        ),
        GoRoute(
          path: '/workspaces/:workspaceId/milestones',
          builder: (_, _) => const Scaffold(body: Text('milestones')),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    await GoRouterNotificationRouteDispatcher(
      router: router,
      resolver: FakeNotificationDeepLinkResolver(
        stubWorkspace: workspace,
        stubMilestone: milestone,
      ),
      firebaseUid: 'uid-1',
    ).dispatch(
      const MilestoneNotificationIntent(
        workspaceId: 'ws-1',
        milestoneId: 'ms-1',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('milestones'), findsOneWidget);
  });
}

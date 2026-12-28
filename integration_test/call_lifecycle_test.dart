import 'dart:async';

import 'package:dev_hub/core/routing/app_route_extras.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/calls/data/models/team_call_model.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/calls/presentation/screens/in_call_screen.dart';
import 'package:dev_hub/features/calls/data/datasource/agora_token_datasource.dart';
import 'package:dev_hub/features/calls/data/datasource/team_call_firestore_datasource.dart';
import 'package:dev_hub/features/calls/data/repository/team_call_repository_impl.dart';
import 'package:dev_hub/features/calls/presentation/screens/outgoing_call_screen.dart';
import 'package:dev_hub/features/calls/domain/call_ringtone_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/mock_call_engine.dart';
import 'helpers/fake_call_stack.dart';
import 'helpers/mock_auth_bloc.dart';
import 'helpers/test_fixtures.dart';

class _FakeAgoraTokenDatasource implements AgoraTokenDatasource {
  @override
  bool get requiresConfiguredAppId => false;

  @override
  Future<AgoraTokenResult> fetchRtcToken({
    required String channelName,
    required int uid,
  }) async {
    return AgoraTokenResult(token: 'rtc-token', appId: 'test-app-id', uid: uid);
  }
}

class _LifecycleFakeFirestore implements TeamCallFirestoreDatasource {
  _LifecycleFakeFirestore(this._entity);

  TeamCallEntity _entity;
  late final StreamController<TeamCallModel?> _controller =
      StreamController<TeamCallModel?>.broadcast(onListen: () => _push());

  TeamCallEntity get entity => _entity;

  void emitAccepted() {
    _entity = _entity.copyWith(
      status: TeamCallStatus.accepted,
      answeredAt: DateTime.utc(2026, 6, 1, 12, 1),
    );
    _push();
  }

  void emitDeclined() {
    _entity = _entity.copyWith(status: TeamCallStatus.declined);
    _push();
  }

  void _push() {
    final c = _entity;
    if (_controller.isClosed) return;
    _controller.add(
      TeamCallModel(
        id: c.id,
        workspaceId: c.workspaceId,
        teamId: c.teamId,
        channelName: c.channelName,
        callerUid: c.callerUid,
        callerName: c.callerName,
        calleeUid: c.calleeUid,
        calleeName: c.calleeName,
        mediaType: c.mediaType,
        status: c.status,
        createdAt: c.createdAt,
        answeredAt: c.answeredAt,
        endedAt: c.endedAt,
        durationSeconds: c.durationSeconds,
        inviteMode: c.inviteMode,
        inviteeUids: c.inviteeUids,
        inviteeNames: c.inviteeNames,
        teamDisplayName: c.teamDisplayName,
        participantResponses: c.participantResponses,
      ),
    );
  }

  @override
  Future<String> createCall(TeamCallModel call) async => call.id;

  @override
  Future<void> updateCall({
    required String workspaceId,
    required String teamId,
    required String callId,
    required Map<String, dynamic> fields,
  }) async {
    if (fields['status'] == 'accepted') {
      emitAccepted();
    }
    if (fields['status'] == 'declined') {
      emitDeclined();
    }
    if (fields['status'] == 'ended') {
      emitEnded();
    }
  }

  void emitEnded() {
    _entity = _entity.copyWith(status: TeamCallStatus.ended);
    _push();
  }

  @override
  Future<bool> updateCallIfActive({
    required String workspaceId,
    required String teamId,
    required String callId,
    required Map<String, dynamic> fields,
  }) async {
    if (_entity.status.isTerminal) return false;
    await updateCall(
      workspaceId: workspaceId,
      teamId: teamId,
      callId: callId,
      fields: fields,
    );
    return true;
  }

  @override
  Stream<TeamCallModel?> watchCall({
    required String workspaceId,
    required String teamId,
    required String callId,
  }) {
    return _controller.stream;
  }

  @override
  Stream<List<TeamCallModel>> watchCallHistory({
    required String workspaceId,
    required String teamId,
    required String participantUid,
    int limit = 30,
  }) => const Stream.empty();

  @override
  Stream<List<TeamCallModel>> watchIncomingRinging({
    required String workspaceId,
    required String teamId,
    required String calleeUid,
  }) => const Stream.empty();

  @override
  Stream<List<TeamCallModel>> watchIncomingRingingForUser(String calleeUid) =>
      const Stream.empty();
}

Widget _host({
  required List<dynamic> overrides,
  required GoRouter router,
  required AuthBloc auth,
}) {
  return ProviderScope(
    overrides: [...overrides],
    child: BlocProvider<AuthBloc>.value(
      value: auth,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('caller transitions from outgoing ringing to active call', (
    tester,
  ) async {
    final auth = mockAuthenticatedAuthBloc();
    final seed = TeamCallEntity(
      id: 'call-life-1',
      workspaceId: IntegrationFixtures.workspaceId,
      teamId: IntegrationFixtures.teamId.toString(),
      channelName: 'life-channel',
      callerUid: 'caller-firebase',
      callerName: 'Caller',
      calleeUid: 'callee',
      calleeName: 'Callee',
      mediaType: CallMediaType.voice,
      status: TeamCallStatus.ringing,
      createdAt: DateTime.utc(2026, 6, 1),
    );
    final lifecycleDs = _LifecycleFakeFirestore(seed);
    final repo = TeamCallRepository(lifecycleDs, FakeStartTeamCallDatasource());

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('home')),
        ),
        GoRoute(
          path: AppRoutePaths.callOutgoing,
          builder: (context, state) {
            final extra = state.extra! as CallRouteExtra;
            return OutgoingCallScreen(
              call: extra.call,
              localFirebaseUid: extra.localFirebaseUid,
            );
          },
        ),
        GoRoute(
          path: AppRoutePaths.callActive,
          builder: (context, state) {
            final extra = state.extra! as CallRouteExtra;
            return InCallScreen(
              call: extra.call,
              localFirebaseUid: extra.localFirebaseUid,
            );
          },
        ),
      ],
    );

    await tester.pumpWidget(
      _host(
        auth: auth,
        router: router,
        overrides: [
          teamCallRepositoryProvider.overrideWithValue(repo),
          callRingtoneServiceProvider.overrideWithValue(
            const NoOpCallRingtoneService(),
          ),
          callPermissionsServiceProvider.overrideWithValue(
            FakeCallPermissionsService(),
          ),
          callEngineFactoryProvider.overrideWithValue(() => MockCallEngine()),
          agoraTokenDatasourceProvider.overrideWithValue(
            _FakeAgoraTokenDatasource(),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    router.push(
      AppRoutePaths.callOutgoing,
      extra: CallRouteExtra(call: seed, localFirebaseUid: 'caller-firebase'),
    );
    await tester.pumpAndSettle();

    expect(find.byType(OutgoingCallScreen), findsOneWidget);
    expect(find.textContaining('Ringing'), findsOneWidget);

    lifecycleDs.emitAccepted();
    await tester.pumpAndSettle();

    expect(find.byType(InCallScreen), findsOneWidget);
    expect(find.byType(OutgoingCallScreen), findsNothing);
  });

  testWidgets('outgoing call pops when callee declines', (tester) async {
    final auth = mockAuthenticatedAuthBloc();
    final seed = TeamCallEntity(
      id: 'call-life-2',
      workspaceId: IntegrationFixtures.workspaceId,
      teamId: IntegrationFixtures.teamId.toString(),
      channelName: 'life-channel-2',
      callerUid: 'caller-firebase',
      callerName: 'Caller',
      calleeUid: 'callee',
      calleeName: 'Callee',
      mediaType: CallMediaType.voice,
      status: TeamCallStatus.ringing,
      createdAt: DateTime.utc(2026, 6, 1),
    );
    final lifecycleDs = _LifecycleFakeFirestore(seed);
    final repo = TeamCallRepository(lifecycleDs, FakeStartTeamCallDatasource());

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('home')),
        ),
        GoRoute(
          path: AppRoutePaths.callOutgoing,
          builder: (context, state) {
            final extra = state.extra! as CallRouteExtra;
            return OutgoingCallScreen(
              call: extra.call,
              localFirebaseUid: extra.localFirebaseUid,
            );
          },
        ),
      ],
    );

    await tester.pumpWidget(
      _host(
        auth: auth,
        router: router,
        overrides: [
          teamCallRepositoryProvider.overrideWithValue(repo),
          callRingtoneServiceProvider.overrideWithValue(
            const NoOpCallRingtoneService(),
          ),
          callPermissionsServiceProvider.overrideWithValue(
            FakeCallPermissionsService(),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    router.push(
      AppRoutePaths.callOutgoing,
      extra: CallRouteExtra(call: seed, localFirebaseUid: 'caller-firebase'),
    );
    await tester.pumpAndSettle();
    expect(find.byType(OutgoingCallScreen), findsOneWidget);

    lifecycleDs.emitDeclined();
    await tester.pumpAndSettle();

    expect(find.byType(OutgoingCallScreen), findsNothing);
    expect(find.text('Call declined'), findsOneWidget);
  });

  testWidgets('incoming accept then remote end closes caller in-call screen', (
    tester,
  ) async {
    final auth = mockAuthenticatedAuthBloc();
    final seed = TeamCallEntity(
      id: 'call-life-3',
      workspaceId: IntegrationFixtures.workspaceId,
      teamId: IntegrationFixtures.teamId.toString(),
      channelName: 'life-channel-3',
      callerUid: 'caller-firebase',
      callerName: 'Caller',
      calleeUid: 'callee',
      calleeName: 'Callee',
      mediaType: CallMediaType.voice,
      status: TeamCallStatus.accepted,
      createdAt: DateTime.utc(2026, 6, 1),
      answeredAt: DateTime.utc(2026, 6, 1, 12, 1),
    );
    final lifecycleDs = _LifecycleFakeFirestore(seed);
    final repo = TeamCallRepository(lifecycleDs, FakeStartTeamCallDatasource());
    final engine = MockCallEngine();

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('home')),
        ),
        GoRoute(
          path: AppRoutePaths.callActive,
          builder: (context, state) {
            final extra = state.extra! as CallRouteExtra;
            return InCallScreen(
              call: extra.call,
              localFirebaseUid: extra.localFirebaseUid,
            );
          },
        ),
      ],
    );

    await tester.pumpWidget(
      _host(
        auth: auth,
        router: router,
        overrides: [
          teamCallRepositoryProvider.overrideWithValue(repo),
          callRingtoneServiceProvider.overrideWithValue(
            const NoOpCallRingtoneService(),
          ),
          callPermissionsServiceProvider.overrideWithValue(
            FakeCallPermissionsService(),
          ),
          callEngineFactoryProvider.overrideWithValue(() => engine),
          agoraTokenDatasourceProvider.overrideWithValue(
            _FakeAgoraTokenDatasource(),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    router.push(
      AppRoutePaths.callActive,
      extra: CallRouteExtra(call: seed, localFirebaseUid: 'caller-firebase'),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.byType(InCallScreen), findsOneWidget);
    expect(engine.joinCount, 1);

    lifecycleDs.emitEnded();
    await tester.pumpAndSettle();

    expect(find.byType(InCallScreen), findsNothing);
    expect(find.text('Call ended'), findsOneWidget);
    expect(engine.leaveCount, greaterThanOrEqualTo(1));
  });
}

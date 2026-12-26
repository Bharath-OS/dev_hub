import 'dart:async';

import 'package:dev_hub/core/routing/app_route_extras.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/calls/data/models/team_call_model.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/calls/presentation/screens/in_call_screen.dart';
import 'package:dev_hub/features/calls/data/datasource/team_call_firestore_datasource.dart';
import 'package:dev_hub/features/calls/data/repository/team_call_repository_impl.dart';
import 'package:dev_hub/features/calls/presentation/screens/outgoing_call_screen.dart';
import 'package:dev_hub/features/calls/domain/call_ringtone_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/mock_call_engine.dart';
import 'helpers/fake_call_stack.dart';
import 'helpers/test_fixtures.dart';

class _LifecycleFakeFirestore implements TeamCallFirestoreDatasource {
  _LifecycleFakeFirestore(this._entity);

  TeamCallEntity _entity;
  final _controller = StreamController<TeamCallModel?>.broadcast();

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
  }

  @override
  Stream<TeamCallModel?> watchCall({
    required String workspaceId,
    required String teamId,
    required String callId,
  }) {
    _push();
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
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('caller transitions from outgoing ringing to active call', (
    tester,
  ) async {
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
      ProviderScope(
        overrides: [
          teamCallRepositoryProvider.overrideWithValue(repo),
          callRingtoneServiceProvider.overrideWithValue(
            const NoOpCallRingtoneService(),
          ),
          callPermissionsServiceProvider.overrideWithValue(
            FakeCallPermissionsService(),
          ),
          callEngineFactoryProvider.overrideWithValue(() => MockCallEngine()),
        ],
        child: MaterialApp.router(routerConfig: router),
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
      ProviderScope(
        overrides: [
          teamCallRepositoryProvider.overrideWithValue(repo),
          callRingtoneServiceProvider.overrideWithValue(
            const NoOpCallRingtoneService(),
          ),
          callPermissionsServiceProvider.overrideWithValue(
            FakeCallPermissionsService(),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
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
}

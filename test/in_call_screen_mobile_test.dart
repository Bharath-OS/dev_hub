import 'dart:async';

import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/core/config/agora_config.dart';
import 'package:dev_hub/features/calls/data/datasource/agora_token_datasource.dart';
import 'package:dev_hub/features/calls/data/datasource/start_team_call_datasource.dart';
import 'package:dev_hub/features/calls/data/datasource/team_call_firestore_datasource.dart';
import 'package:dev_hub/features/calls/data/models/team_call_model.dart';
import 'package:dev_hub/features/calls/data/repository/team_call_repository_impl.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/domain/failures/start_team_call_failure.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/calls/presentation/screens/in_call_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'mock_call_engine.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _FakeAgoraTokenDatasource implements AgoraTokenDatasource {
  final bool fail;
  @override
  final bool requiresConfiguredAppId;

  _FakeAgoraTokenDatasource({
    this.fail = false,
    this.requiresConfiguredAppId = false,
  });

  @override
  Future<AgoraTokenResult> fetchRtcToken({
    required String channelName,
    required int uid,
  }) async {
    if (fail) {
      throw Exception('token unavailable');
    }
    return AgoraTokenResult(token: 'rtc-token', appId: 'test-app-id', uid: uid);
  }
}

class _FakeStartDatasource implements StartTeamCallDatasource {
  @override
  Future<Either<StartTeamCallFailure, TeamCallEntity>> startCall({
    required String workspaceId,
    required String teamId,
    required CallMediaType mediaType,
    required TeamCallInviteMode inviteMode,
    String? teamDisplayName,
    List<String> calleeGithubIds = const [],
    String? calleeDisplayName,
  }) async => throw UnimplementedError();
}

class _ControllableCallFirestore implements TeamCallFirestoreDatasource {
  _ControllableCallFirestore(this._entity)
    : _controller = StreamController<TeamCallModel?>.broadcast(sync: true) {
    _controller.onListen = () => _controller.add(_model(_entity));
  }

  TeamCallEntity _entity;
  final StreamController<TeamCallModel?> _controller;

  void emit(TeamCallEntity entity) {
    _entity = entity;
    _controller.add(_model(entity));
  }

  TeamCallModel _model(TeamCallEntity c) => TeamCallModel(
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
  );

  @override
  Future<String> createCall(TeamCallModel call) async => call.id;

  @override
  Future<void> updateCall({
    required String workspaceId,
    required String teamId,
    required String callId,
    required Map<String, dynamic> fields,
  }) async {}

  @override
  Future<bool> updateCallIfActive({
    required String workspaceId,
    required String teamId,
    required String callId,
    required Map<String, dynamic> fields,
  }) async => true;

  @override
  Stream<TeamCallModel?> watchCall({
    required String workspaceId,
    required String teamId,
    required String callId,
  }) => _controller.stream;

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

UserEntity _testUser() {
  final now = DateTime.utc(2026, 1, 1);
  return UserEntity(
    id: 'local-uid',
    githubId: 1,
    githubUsername: 'caller',
    displayName: 'Caller',
    avatarUrl: '',
    email: 'a@example.com',
    subscription: null,
    createdAt: now,
    lastSeen: now,
  );
}

TeamCallEntity _voiceCall() {
  return TeamCallEntity(
    id: 'call-1',
    workspaceId: 'ws',
    teamId: '1',
    channelName: 'channel-1',
    callerUid: 'local-uid',
    callerName: 'Caller',
    calleeUid: 'peer',
    calleeName: 'Peer',
    mediaType: CallMediaType.voice,
    status: TeamCallStatus.accepted,
    createdAt: DateTime.utc(2026, 6, 1),
    answeredAt: DateTime.utc(2026, 6, 1),
  );
}

List<dynamic> _baseOverrides({
  required MockCallEngine engine,
  required TeamCallRepository repo,
  AgoraTokenDatasource? token,
}) => [
  callEngineFactoryProvider.overrideWithValue(() => engine),
  agoraTokenDatasourceProvider.overrideWithValue(
    token ?? _FakeAgoraTokenDatasource(),
  ),
  teamCallRepositoryProvider.overrideWithValue(repo),
];

Widget _wrap({
  required Widget child,
  required List overrides,
  required AuthBloc auth,
}) {
  return ProviderScope(
    overrides: overrides.cast(),
    child: BlocProvider<AuthBloc>.value(
      value: auth,
      child: MaterialApp(home: child),
    ),
  );
}

void main() {
  late _MockAuthBloc auth;
  late _ControllableCallFirestore firestore;
  late TeamCallRepository repo;

  setUp(() {
    auth = _MockAuthBloc();
    when(() => auth.state).thenReturn(AuthSuccess(_testUser()));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());
    firestore = _ControllableCallFirestore(_voiceCall());
    repo = TeamCallRepository(firestore, _FakeStartDatasource());
  });

  testWidgets('shows Agora configuration error without dart-define app id', (
    tester,
  ) async {
    if (AgoraConfig.isConfigured) {
      markTestSkipped('AGORA_APP_ID is set for this test run');
    }
    addTearDown(tester.view.resetPhysicalSize);
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(
      _wrap(
        auth: auth,
        overrides: _baseOverrides(
          engine: MockCallEngine(),
          repo: repo,
          token: _FakeAgoraTokenDatasource(requiresConfiguredAppId: true),
        ),
        child: InCallScreen(call: _voiceCall(), localFirebaseUid: 'local-uid'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Connection problem'), findsOneWidget);
    expect(find.textContaining('Agora App ID'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders in-call controls at 360px when RTC join succeeds', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;

    final engine = MockCallEngine();

    await tester.pumpWidget(
      _wrap(
        auth: auth,
        overrides: _baseOverrides(engine: engine, repo: repo),
        child: InCallScreen(call: _voiceCall(), localFirebaseUid: 'local-uid'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('Mute'), findsOneWidget);
    expect(find.text('End'), findsOneWidget);
    expect(engine.joinCount, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows connection error when token fetch fails', (tester) async {
    await tester.pumpWidget(
      _wrap(
        auth: auth,
        overrides: _baseOverrides(
          engine: MockCallEngine(),
          repo: repo,
          token: _FakeAgoraTokenDatasource(fail: true),
        ),
        child: InCallScreen(call: _voiceCall(), localFirebaseUid: 'local-uid'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Connection problem'), findsOneWidget);
    expect(
      find.textContaining('Could not join the call'),
      findsOneWidget,
    );
  });

  testWidgets(
    'Agora-not-configured marks join finished (error UI, not stuck joining)',
    (tester) async {
      if (AgoraConfig.isConfigured) {
        markTestSkipped('AGORA_APP_ID is set for this test run');
      }
      addTearDown(tester.view.resetPhysicalSize);
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(
        _wrap(
          auth: auth,
          overrides: _baseOverrides(
            engine: MockCallEngine(),
            repo: repo,
            token: _FakeAgoraTokenDatasource(requiresConfiguredAppId: true),
          ),
          child: InCallScreen(call: _voiceCall(), localFirebaseUid: 'local-uid'),
        ),
      );
      await tester.pumpAndSettle();

      // Early Agora return used to skip _joinFinished; error UI proves the
      // try/finally path completed (joining spinner is gone).
      expect(find.textContaining('Agora App ID'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('End'), findsOneWidget);
    },
  );

}

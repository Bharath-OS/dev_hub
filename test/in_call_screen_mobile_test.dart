import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/core/config/agora_config.dart';
import 'package:dev_hub/features/calls/data/datasource/agora_token_datasource.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/calls/presentation/screens/in_call_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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

  setUp(() {
    auth = _MockAuthBloc();
    when(() => auth.state).thenReturn(AuthSuccess(_testUser()));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());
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
        overrides: [
          callEngineFactoryProvider.overrideWithValue(() => MockCallEngine()),
          agoraTokenDatasourceProvider.overrideWithValue(
            _FakeAgoraTokenDatasource(requiresConfiguredAppId: true),
          ),
        ],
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
        overrides: [
          callEngineFactoryProvider.overrideWithValue(() => engine),
          agoraTokenDatasourceProvider.overrideWithValue(
            _FakeAgoraTokenDatasource(),
          ),
        ],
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
        overrides: [
          callEngineFactoryProvider.overrideWithValue(() => MockCallEngine()),
          agoraTokenDatasourceProvider.overrideWithValue(
            _FakeAgoraTokenDatasource(fail: true),
          ),
        ],
        child: InCallScreen(call: _voiceCall(), localFirebaseUid: 'local-uid'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Connection problem'), findsOneWidget);
    expect(find.textContaining('token unavailable'), findsOneWidget);
  });
}

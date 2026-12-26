import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/calls/domain/call_ringtone_service.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/calls/presentation/screens/outgoing_call_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../integration_test/helpers/fake_call_stack.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

UserEntity _caller() => UserEntity(
  id: 'caller-firebase',
  githubId: 1,
  githubUsername: 'caller',
  displayName: 'Caller',
  avatarUrl: '',
  email: 'caller@example.com',
  subscription: null,
  createdAt: DateTime.utc(2026),
  lastSeen: DateTime.utc(2026),
);

void main() {
  testWidgets('OutgoingCallScreen dispose does not use ref unsafely', (
    tester,
  ) async {
    final auth = _MockAuthBloc();
    when(() => auth.state).thenReturn(AuthSuccess(_caller()));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());

    final call = TeamCallEntity(
      id: 'call-dispose-1',
      workspaceId: 'ws',
      teamId: '1',
      channelName: 'dispose-channel',
      callerUid: 'caller-firebase',
      callerName: 'Caller',
      calleeUid: 'callee',
      calleeName: 'Callee',
      mediaType: CallMediaType.voice,
      status: TeamCallStatus.ringing,
      createdAt: DateTime.utc(2026, 6, 1),
    );
    final repo = buildFakeTeamCallRepository(seedCall: call);
    final navKey = GlobalKey<NavigatorState>();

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
        child: BlocProvider<AuthBloc>.value(
          value: auth,
          child: MaterialApp(
            navigatorKey: navKey,
            home: const Scaffold(body: Text('home')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    navKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) =>
            OutgoingCallScreen(call: call, localFirebaseUid: 'caller-firebase'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(OutgoingCallScreen), findsOneWidget);

    navKey.currentState!.pop();
    await tester.pumpAndSettle();

    expect(find.byType(OutgoingCallScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

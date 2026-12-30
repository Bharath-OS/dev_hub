import 'dart:async';

import 'package:dev_hub/core/routing/app_route_extras.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/core/routing/router_scope.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/calls/data/datasource/start_team_call_datasource.dart';
import 'package:dev_hub/features/calls/data/datasource/team_call_firestore_datasource.dart';
import 'package:dev_hub/features/calls/data/models/team_call_model.dart';
import 'package:dev_hub/features/calls/data/repository/team_call_repository_impl.dart';
import 'package:dev_hub/features/calls/domain/call_ringtone_service.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/domain/failures/start_team_call_failure.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/calls/presentation/widgets/incoming_call_host.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// BlocBase stand-in so Host can subscribe to real state/stream emissions.
class _ControllableAuthBloc extends Cubit<AuthState> implements AuthBloc {
  _ControllableAuthBloc(super.initial);

  void emitState(AuthState next) => emit(next);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeStart implements StartTeamCallDatasource {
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

class _RingingDatasource implements TeamCallFirestoreDatasource {
  final Map<String, StreamController<List<TeamCallModel>>> byUid = {};
  int listens = 0;

  StreamController<List<TeamCallModel>> controllerFor(String uid) =>
      byUid.putIfAbsent(
        uid,
        () => StreamController<List<TeamCallModel>>.broadcast(),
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
  }) => const Stream.empty();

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
  Stream<List<TeamCallModel>> watchIncomingRingingForUser(String calleeUid) {
    listens++;
    return controllerFor(calleeUid).stream;
  }
}

UserEntity _user(String id) {
  final now = DateTime.utc(2026, 1, 1);
  return UserEntity(
    id: id,
    githubId: 1,
    githubUsername: id,
    displayName: id,
    avatarUrl: '',
    email: '$id@example.com',
    subscription: null,
    createdAt: now,
    lastSeen: now,
  );
}

TeamCallModel _ringing(String id, String calleeUid) => TeamCallModel(
  id: id,
  workspaceId: 'ws',
  teamId: '1',
  channelName: 'ch-$id',
  callerUid: 'caller',
  callerName: 'Caller',
  calleeUid: calleeUid,
  calleeName: 'You',
  mediaType: CallMediaType.voice,
  status: TeamCallStatus.ringing,
  createdAt: DateTime.utc(2026, 6, 1),
  inviteeUids: [calleeUid],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _ControllableAuthBloc auth;
  late _RingingDatasource datasource;
  late TeamCallRepository repo;
  late GlobalKey<NavigatorState> navKey;

  setUp(() {
    auth = _ControllableAuthBloc(AuthSessionNotFound());
    datasource = _RingingDatasource();
    repo = TeamCallRepository(datasource, _FakeStart());
    navKey = GlobalKey<NavigatorState>();
  });

  tearDown(() async {
    await auth.close();
    for (final c in datasource.byUid.values) {
      await c.close();
    }
  });

  Future<void> pumpHost(WidgetTester tester) async {
    final router = GoRouter(
      navigatorKey: navKey,
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(body: Text('home')),
        ),
        GoRoute(
          path: AppRoutePaths.callIncoming,
          parentNavigatorKey: navKey,
          builder: (context, state) {
            final extra = state.extra as CallRouteExtra?;
            return Scaffold(
              body: Text('incoming:${extra?.call.id ?? 'missing'}'),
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
        ],
        child: BlocProvider<AuthBloc>.value(
          value: auth,
          child: RouterScope(
            router: router,
            child: MaterialApp.router(
              routerConfig: router,
              builder: (context, child) =>
                  IncomingCallHost(child: child ?? const SizedBox.shrink()),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('incoming call listen error snackbar dismisses itself', (
    tester,
  ) async {
    auth.emitState(AuthSuccess(_user('user-error')));
    await pumpHost(tester);

    // Exception (not Error) so Riverpod retries and the provider stays in
    // loading-with-error — the state the host must still surface.
    datasource.controllerFor('user-error').addError(
      Exception('permission-denied'),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text("Couldn't check for incoming calls"), findsOneWidget);
    final snack = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(snack.persist, isFalse);
    expect(snack.duration, const Duration(seconds: 6));

    // Duration starts after the entrance animation finishes.
    await tester.pump(const Duration(milliseconds: 750));
    await tester.pump(const Duration(seconds: 6));
    await tester.pump(const Duration(milliseconds: 750));
    expect(find.text("Couldn't check for incoming calls"), findsNothing);
  });

  testWidgets('retries do not repeat the listen error snackbar', (
    tester,
  ) async {
    const message = "Couldn't check for incoming calls";
    auth.emitState(AuthSuccess(_user('user-retry')));
    await pumpHost(tester);
    final calls = datasource.controllerFor('user-retry');

    Future<void> partialFailure() async {
      // The working query emits first, then the other one is denied.
      calls.add(const []);
      await tester.pump();
      calls.addError(Exception('[cloud_firestore/permission-denied]'));
      await tester.pump();
      await tester.pump();
    }

    Future<void> waitOutSnackbar() async {
      await tester.pump(const Duration(milliseconds: 750));
      await tester.pump(const Duration(seconds: 6));
      await tester.pump(const Duration(milliseconds: 750));
      await tester.pump(const Duration(milliseconds: 750));
    }

    await partialFailure();
    expect(find.text(message), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    expect(datasource.listens, 2);
    await partialFailure();

    await waitOutSnackbar();
    expect(find.text(message), findsNothing);

    await tester.pump(const Duration(seconds: 30));
    expect(datasource.listens, 2);

    auth.emitState(AuthOrgVerifying(_user('user-retry')));
    await tester.pump();
    auth.emitState(AuthOrgAdminSuccess(_user('user-retry')));
    await tester.pump();
    await partialFailure();
    expect(find.text(message), findsNothing);
  });

  testWidgets('Retry listens again and reports a repeated failure', (
    tester,
  ) async {
    const message = "Couldn't check for incoming calls";
    auth.emitState(AuthSuccess(_user('user-manual')));
    await pumpHost(tester);
    final calls = datasource.controllerFor('user-manual');

    calls.addError(StateError('listen failed'));
    await tester.pump();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(datasource.listens, 2);

    calls.addError(StateError('listen failed'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));
    expect(find.text(message), findsOneWidget);
  });

  testWidgets('opens incoming screen via RouterScope (above GoRouter)', (
    tester,
  ) async {
    auth.emitState(AuthSuccess(_user('user-a')));
    await pumpHost(tester);

    datasource.controllerFor('user-a').add([_ringing('call-42', 'user-a')]);
    await tester.pumpAndSettle();

    expect(find.text('incoming:call-42'), findsOneWidget);
    expect(find.text('home'), findsNothing);
  });

  testWidgets('starts listening after sign-in following first build', (
    tester,
  ) async {
    await pumpHost(tester);
    expect(find.text('home'), findsOneWidget);

    auth.emitState(AuthSuccess(_user('user-b')));
    await tester.pump();
    await tester.pump();

    datasource.controllerFor('user-b').add([_ringing('call-b', 'user-b')]);
    await tester.pumpAndSettle();

    expect(find.text('incoming:call-b'), findsOneWidget);
  });

  testWidgets('stops presenting for previous user after sign-out', (
    tester,
  ) async {
    auth.emitState(AuthSuccess(_user('user-c')));
    await pumpHost(tester);

    auth.emitState(AuthLogoutSuccess());
    await tester.pump();
    await tester.pump();

    datasource.controllerFor('user-c').add([_ringing('call-late', 'user-c')]);
    await tester.pumpAndSettle();

    expect(find.text('incoming:call-late'), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('restarts listener on account switch', (tester) async {
    auth.emitState(AuthSuccess(_user('user-1')));
    await pumpHost(tester);

    auth.emitState(AuthSuccess(_user('user-2')));
    await tester.pump();
    await tester.pump();

    datasource.controllerFor('user-1').add([_ringing('call-old', 'user-1')]);
    await tester.pumpAndSettle();
    expect(find.text('incoming:call-old'), findsNothing);

    datasource.controllerFor('user-2').add([_ringing('call-new', 'user-2')]);
    await tester.pumpAndSettle();
    expect(find.text('incoming:call-new'), findsOneWidget);
  });
}

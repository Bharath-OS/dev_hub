import 'package:dev_hub/core/routing/app_route_extras.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/calls/data/repository/team_call_repository_impl.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/calls/presentation/screens/outgoing_call_screen.dart';
import 'package:dev_hub/features/calls/domain/call_ringtone_service.dart';
import 'package:dev_hub/features/calls/presentation/services/team_call_starter.dart';
import 'package:dev_hub/features/calls/presentation/widgets/team_call_recipient_picker_sheet.dart';
import 'package:dev_hub/features/membership/data/model/member_model.dart';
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

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('successful 1:1 start opens outgoing call UI', (tester) async {
    final auth = mockAuthenticatedAuthBloc();
    final repo = buildFakeTeamCallRepository();
    final overrides = _callOverrides(repo, includeMockEngine: true);
    final rootKey = GlobalKey<NavigatorState>();
    final router = GoRouter(
      navigatorKey: rootKey,
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) =>
              const _StartCallHarness(calleeGithubId: 'callee-1'),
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
        overrides: [...overrides],
        child: BlocProvider<AuthBloc>.value(
          value: auth,
          child: MaterialApp.router(routerConfig: router),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('start-call-btn')));
    await tester.pumpAndSettle();

    expect(find.byType(OutgoingCallScreen), findsOneWidget);
    expect(find.textContaining('Ringing'), findsOneWidget);
  });

  testWidgets('callee_not_on_app shows friendly SnackBar without crashing', (
    tester,
  ) async {
    final auth = mockAuthenticatedAuthBloc();
    final repo = buildFakeTeamCallRepository(calleeGithubIdNotOnApp: '0');
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => const _StartCallHarness(calleeGithubId: '0'),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [..._callOverrides(repo)],
        child: BlocProvider<AuthBloc>.value(
          value: auth,
          child: MaterialApp.router(routerConfig: router),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('start-call-btn')));
    await tester.pumpAndSettle();

    expect(
      find.text('Alex hasn\'t joined dev_hub yet, so you can\'t call them'),
      findsOneWidget,
    );
    expect(find.byType(OutgoingCallScreen), findsNothing);
  });
}

Iterable _callOverrides(
  TeamCallRepository repo, {
  bool includeMockEngine = false,
}) sync* {
  yield teamCallRepositoryProvider.overrideWithValue(repo);
  yield callPermissionsServiceProvider.overrideWithValue(
    FakeCallPermissionsService(),
  );
  yield callRingtoneServiceProvider.overrideWithValue(
    const NoOpCallRingtoneService(),
  );
  if (includeMockEngine) {
    yield callEngineFactoryProvider.overrideWithValue(() => MockCallEngine());
  }
}

class _StartCallHarness extends ConsumerWidget {
  const _StartCallHarness({required this.calleeGithubId});

  final String calleeGithubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Center(
        child: FilledButton(
          key: const Key('start-call-btn'),
          onPressed: () => TeamCallStarter.startTeamCall(
            context: context,
            ref: ref,
            workspaceId: IntegrationFixtures.workspaceId,
            teamId: IntegrationFixtures.teamId.toString(),
            teamDisplayName: 'Team',
            callerFirebaseUid: 'caller-firebase',
            members: [
              MemberModel(
                uid: calleeGithubId,
                workspaceId: IntegrationFixtures.workspaceId,
                memberName: 'Alex',
                githubUsername: 'alex',
                memberEmail: 'alex@example.com',
                memberAvatarUrl: '',
                role: 'member',
                joinedAt: DateTime.utc(2026),
                invitedBy: 'admin-1',
              ),
            ],
            mediaType: CallMediaType.voice,
            selection: TeamCallRecipientSelection(
              inviteMode: TeamCallInviteMode.oneToOne,
              selectedMembers: [
                MemberModel(
                  uid: calleeGithubId,
                  workspaceId: IntegrationFixtures.workspaceId,
                  memberName: 'Alex',
                  githubUsername: 'alex',
                  memberEmail: 'alex@example.com',
                  memberAvatarUrl: '',
                  role: 'member',
                  joinedAt: DateTime.utc(2026),
                  invitedBy: 'admin-1',
                ),
              ],
            ),
          ),
          child: const Text('Start call'),
        ),
      ),
    );
  }
}

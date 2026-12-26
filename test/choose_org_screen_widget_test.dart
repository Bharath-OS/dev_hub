import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/auth/presentation/pages/choose_org_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

GitHubOrgInfo _org({
  required String login,
  String role = 'admin',
}) =>
    GitHubOrgInfo(
      id: login,
      login: login,
      avatarUrl: '',
      role: role,
    );

UserEntity _userWithOrgs(List<GitHubOrgInfo> orgs) => UserEntity(
      id: 'u1',
      githubId: 1,
      githubUsername: 'dev',
      displayName: 'Dev User',
      email: 'dev@example.com',
      avatarUrl: '',
      subscription: null,
      createdAt: DateTime(2024),
      lastSeen: DateTime(2024),
      allOrganizations: orgs,
    );

void main() {
  late _MockAuthBloc authBloc;

  setUp(() {
    authBloc = _MockAuthBloc();
    when(() => authBloc.state).thenReturn(AuthInitial());
    when(() => authBloc.stream).thenAnswer((_) => const Stream.empty());
  });

  Future<void> pumpChooseOrg(
    WidgetTester tester,
    UserEntity user, {
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<AuthBloc>.value(
          value: authBloc,
          child: ChooseOrgScreen(user: user),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows org cards and enables continue for admin selection at 390px',
      (tester) async {
    await pumpChooseOrg(
      tester,
      _userWithOrgs([
        _org(login: 'acme', role: 'admin'),
        _org(login: 'beta', role: 'member'),
      ]),
    );

    expect(find.text('acme'), findsOneWidget);
    expect(find.text('beta'), findsOneWidget);
    expect(find.text('Continue as Admin'), findsOneWidget);
  });

  testWidgets('member-only filter empty state is actionable', (tester) async {
    await pumpChooseOrg(
      tester,
      _userWithOrgs([
        _org(login: 'acme', role: 'admin'),
      ]),
    );

    await tester.tap(find.text('Member (0)'));
    await tester.pumpAndSettle();

    expect(
      find.text('No organizations match the selected filter.'),
      findsOneWidget,
    );
    expect(find.text('Continue as Admin'), findsOneWidget);
  });

  testWidgets('no organizations shows helpful empty state', (tester) async {
    await pumpChooseOrg(tester, _userWithOrgs(const []));

    expect(find.text('No organizations available'), findsOneWidget);
    expect(find.text('Refresh from GitHub'), findsOneWidget);
  });
}
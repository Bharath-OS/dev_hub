import 'dart:async';

import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/auth/presentation/pages/choose_org_screen.dart';
import 'package:dev_hub/shared/presentation/widgets/primary_button.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

GitHubOrgInfo _org({required String login, String role = 'admin'}) =>
    GitHubOrgInfo(id: login, login: login, avatarUrl: '', role: role);

UserEntity _userWithOrgs(
  List<GitHubOrgInfo> orgs, {
  String? currentLogin,
  List<GitHubOrgInfo>? ownOrganizations,
}) => UserEntity(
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
  ownOrganizations: ownOrganizations,
  currentOrganizationId: currentLogin,
  currentOrganizationLogin: currentLogin,
);

void main() {
  late _MockAuthBloc authBloc;
  late StreamController<AuthState> authEvents;

  setUpAll(() {
    registerFallbackValue(AuthOrgVerification(_userWithOrgs(const [])));
  });

  setUp(() {
    authBloc = _MockAuthBloc();
    authEvents = StreamController<AuthState>.broadcast();
    when(() => authBloc.state).thenReturn(AuthInitial());
    when(() => authBloc.stream).thenAnswer((_) => authEvents.stream);
    when(() => authBloc.add(any())).thenReturn(null);
  });

  tearDown(() => authEvents.close());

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

  testWidgets(
    'shows org cards and enables continue for admin selection at 390px',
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
    },
  );

  testWidgets('no organizations shows helpful empty state', (tester) async {
    await pumpChooseOrg(tester, _userWithOrgs(const []));

    expect(find.text('No organizations available'), findsOneWidget);
    expect(find.text('Refresh'), findsOneWidget);
  });

  testWidgets('opening select organization refetches GitHub organizations', (
    tester,
  ) async {
    final user = _userWithOrgs([_org(login: 'acme')]);
    await pumpChooseOrg(tester, user);

    verify(() => authBloc.add(any(that: isA<AuthOrgVerification>()))).called(1);
  });

  testWidgets('back returns to the previous screen', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final user = _userWithOrgs([
      _org(login: 'acme'),
      _org(login: 'beta', role: 'member'),
    ], currentLogin: 'acme');
    final router = GoRouter(
      initialLocation: '/profile',
      routes: [
        GoRoute(
          path: '/profile',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.push('/choose'),
              child: const Text('open-chooser'),
            ),
          ),
        ),
        GoRoute(
          path: '/choose',
          builder: (_, _) => BlocProvider<AuthBloc>.value(
            value: authBloc,
            child: ChooseOrgScreen(user: user),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.text('open-chooser'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Back'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('open-chooser'), findsOneWidget);
  });

  testWidgets('retry on the populated screen refetches organizations', (
    tester,
  ) async {
    await pumpChooseOrg(
      tester,
      _userWithOrgs([
        _org(login: 'acme'),
        _org(login: 'beta', role: 'member'),
      ], currentLogin: 'acme'),
    );

    expect(find.byTooltip('Retry'), findsOneWidget);
    await tester.tap(find.byTooltip('Retry'));
    await tester.pump();
    verify(() => authBloc.add(any(that: isA<AuthOrgVerification>()))).called(2);
  });

  testWidgets('refreshed list shows a previously missing member organization', (
    tester,
  ) async {
    final cached = _userWithOrgs([_org(login: 'acme')], currentLogin: 'acme');
    await pumpChooseOrg(tester, cached);
    expect(find.text('beta'), findsNothing);

    final refreshed = _userWithOrgs([
      _org(login: 'acme'),
      _org(login: 'beta', role: 'member'),
    ], currentLogin: 'acme');
    authEvents.add(AuthOrgSuccess(refreshed));
    await tester.pump();
    await tester.pump();

    expect(find.text('acme'), findsOneWidget);
    expect(find.text('beta'), findsOneWidget);
  });

  testWidgets('does not fall back to admin-only organizations', (tester) async {
    await pumpChooseOrg(
      tester,
      _userWithOrgs(const [], ownOrganizations: [_org(login: 'acme')]),
    );

    expect(find.text('No organizations available'), findsOneWidget);
    expect(find.text('acme'), findsNothing);
  });

  testWidgets('continue is disabled with one organization', (tester) async {
    await pumpChooseOrg(
      tester,
      _userWithOrgs([_org(login: 'acme')], currentLogin: 'acme'),
    );

    final button = tester.widget<PrimaryButton>(find.byType(PrimaryButton));
    expect(button.onPressed, isNull);
  });

  testWidgets(
    'continue is disabled when the current organization is selected',
    (tester) async {
      await pumpChooseOrg(
        tester,
        _userWithOrgs([
          _org(login: 'acme'),
          _org(login: 'beta', role: 'member'),
        ], currentLogin: 'acme'),
      );

      final button = tester.widget<PrimaryButton>(find.byType(PrimaryButton));
      expect(button.onPressed, isNull);
    },
  );

  testWidgets('continue enables after selecting a different organization', (
    tester,
  ) async {
    await pumpChooseOrg(
      tester,
      _userWithOrgs([
        _org(login: 'acme'),
        _org(login: 'beta', role: 'member'),
      ], currentLogin: 'acme'),
    );

    await tester.tap(find.text('beta'));
    await tester.pump();

    final button = tester.widget<PrimaryButton>(find.byType(PrimaryButton));
    expect(button.onPressed, isNotNull);
  });
}

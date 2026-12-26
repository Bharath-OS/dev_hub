import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/profile/bloc/profile_bloc.dart';
import 'package:dev_hub/features/profile/data/profile_push_preferences_store.dart';
import 'package:dev_hub/features/profile/presentation/profile_screen.dart';
import 'package:dev_hub/features/profile/presentation/widgets/notification_preferences_section.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';
import 'package:dev_hub/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_nav_bar.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockProfileBloc extends Mock implements ProfileBloc {}

class _FakePushDatasource implements ProfilePushPreferencesDatasource {
  @override
  Future<Map<String, dynamic>?> readUserFields(String userId) async => {
        'pushNotificationsEnabled': true,
      };

  @override
  Future<void> mergeUserFields(
    String userId,
    Map<String, dynamic> fields,
  ) async {}
}

UserEntity _user() => UserEntity(
      id: 'uid-1',
      githubId: 7,
      githubUsername: 'ada',
      displayName: 'Ada Lovelace',
      email: 'ada@example.com',
      avatarUrl: '',
      subscription: null,
      createdAt: DateTime(2024, 1, 1),
      lastSeen: DateTime(2024, 1, 2),
      currentOrganizationLogin: 'acme',
      currentRole: 'admin',
      allOrganizations: [
        GitHubOrgInfo(
          id: '1',
          login: 'acme',
          avatarUrl: '',
          role: 'admin',
        ),
      ],
    );

void main() {
  late _MockAuthBloc auth;
  late _MockProfileBloc profile;

  setUp(() {
    auth = _MockAuthBloc();
    profile = _MockProfileBloc();
    when(() => auth.state).thenReturn(AuthOrgAdminSuccess(_user()));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());
    when(() => profile.state).thenReturn(ProfileInitial());
    when(() => profile.stream).thenAnswer((_) => const Stream.empty());
  });

  testWidgets('bottom nav exposes Profile with icon and text label', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: CustomNavBar(currentIndex: 3, onTap: (_) {}),
        ),
      ),
    );

    expect(find.text('Profile'), findsOneWidget);
    expect(find.byIcon(Icons.person), findsOneWidget);
  });

  testWidgets(
    'profile screen shows labeled entry points for edit, settings, plan, sign out',
    (tester) async {
      tester.view.physicalSize = const Size(390, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profilePushPrefsStoreProvider.overrideWithValue(
              ProfilePushPreferencesStore(_FakePushDatasource()),
            ),
            userBillingSnapshotProvider('uid-1').overrideWith(
              (ref) => Stream.value(
                const UserBillingSnapshot(
                  plan: SubscriptionPlan.free,
                  status: 'active',
                  workspacesCreatedCount: 0,
                ),
              ),
            ),
          ],
          child: MaterialApp(
            home: MultiBlocProvider(
              providers: [
                BlocProvider<AuthBloc>.value(value: auth),
                BlocProvider<ProfileBloc>.value(value: profile),
              ],
              child: const ProfileScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('profile-entry-edit-display-name')), findsOneWidget);
      expect(find.text('Edit display name'), findsOneWidget);

      expect(find.byKey(const ValueKey('profile-entry-settings')), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);

      expect(find.byKey(const ValueKey('profile-entry-plan')), findsOneWidget);
      expect(find.text('Plan & billing'), findsOneWidget);

      expect(find.byKey(const ValueKey('profile-entry-sign-out')), findsOneWidget);
      expect(find.text('Sign out'), findsOneWidget);

      expect(find.byIcon(Icons.person_outline), findsWidgets);
      expect(find.byIcon(Icons.settings_outlined), findsOneWidget);
      expect(find.byIcon(Icons.workspace_premium), findsOneWidget);
      expect(find.byIcon(Icons.logout_rounded), findsOneWidget);
    },
  );

  testWidgets('Plan & billing entry navigates to subscription settings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = GoRouter(
      initialLocation: '/profile-home',
      routes: [
        GoRoute(
          path: '/profile-home',
          builder: (_, _) => MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: auth),
              BlocProvider<ProfileBloc>.value(value: profile),
            ],
            child: const ProfileScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutePaths.subscriptionManage,
          builder: (_, _) => const Scaffold(
            body: Text('subscription-settings-screen'),
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profilePushPrefsStoreProvider.overrideWithValue(
            ProfilePushPreferencesStore(_FakePushDatasource()),
          ),
          userBillingSnapshotProvider('uid-1').overrideWith(
            (ref) => Stream.value(
              const UserBillingSnapshot(
                plan: SubscriptionPlan.free,
                status: 'active',
                workspacesCreatedCount: 0,
              ),
            ),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const ValueKey('profile-entry-plan')));
    await tester.tap(find.byKey(const ValueKey('profile-entry-plan')));
    await tester.pumpAndSettle();

    expect(find.text('subscription-settings-screen'), findsOneWidget);
  });

  testWidgets('Edit display name entry opens the edit sheet', (tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profilePushPrefsStoreProvider.overrideWithValue(
            ProfilePushPreferencesStore(_FakePushDatasource()),
          ),
          userBillingSnapshotProvider('uid-1').overrideWith(
            (ref) => Stream.value(
              const UserBillingSnapshot(
                plan: SubscriptionPlan.free,
                status: 'active',
                workspacesCreatedCount: 0,
              ),
            ),
          ),
        ],
        child: MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: auth),
              BlocProvider<ProfileBloc>.value(value: profile),
            ],
            child: const ProfileScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const ValueKey('profile-entry-edit-display-name')),
    );
    await tester.tap(
      find.byKey(const ValueKey('profile-entry-edit-display-name')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Edit Display Name'), findsOneWidget);
    expect(
      find.text(
        'This name is shown in DevHub. It does not change your GitHub username.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Sign out entry opens confirmation dialog', (tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profilePushPrefsStoreProvider.overrideWithValue(
            ProfilePushPreferencesStore(_FakePushDatasource()),
          ),
          userBillingSnapshotProvider('uid-1').overrideWith(
            (ref) => Stream.value(
              const UserBillingSnapshot(
                plan: SubscriptionPlan.free,
                status: 'active',
                workspacesCreatedCount: 0,
              ),
            ),
          ),
        ],
        child: MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: auth),
              BlocProvider<ProfileBloc>.value(value: profile),
            ],
            child: const ProfileScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const ValueKey('profile-entry-sign-out')),
    );
    await tester.tap(find.byKey(const ValueKey('profile-entry-sign-out')));
    await tester.pumpAndSettle();

    expect(find.textContaining('logout'), findsWidgets);
  });
}
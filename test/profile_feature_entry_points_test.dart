import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/notifications/data/notification_preferences_repository.dart';
import 'package:dev_hub/features/notifications/data/user_notification_preferences_datasource.dart';
import 'package:dev_hub/features/notifications/domain/push_messaging_gateway.dart';
import 'package:dev_hub/features/notifications/presentation/providers/notification_providers.dart';
import 'package:dev_hub/features/notifications/presentation/push_notification_coordinator.dart';
import 'package:dev_hub/features/profile/bloc/profile_bloc.dart';
import 'package:dev_hub/features/profile/data/profile_push_preferences_providers.dart';
import 'package:dev_hub/features/profile/data/profile_push_preferences_store.dart';
import 'package:dev_hub/features/profile/presentation/profile_screen.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';
import 'package:dev_hub/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:dev_hub/shared/domain/usecase/select_profile_picture_use_case.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_nav_bar.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockProfileBloc extends Mock implements ProfileBloc {}

class _MockSelectPicture extends Mock implements SelectProfilePictureUseCase {}

class _FakePushDatasource implements ProfilePushPreferencesDatasource {
  int mergeCount = 0;
  bool? lastEnabled;
  Object? throwOnMerge;

  @override
  Future<Map<String, dynamic>?> readUserFields(String userId) async => {
    'pushNotificationsEnabled': true,
  };

  @override
  Future<void> mergeUserFields(
    String userId,
    Map<String, dynamic> fields,
  ) async {
    mergeCount++;
    lastEnabled = fields['pushNotificationsEnabled'] as bool?;
    final err = throwOnMerge;
    if (err != null) throw err;
  }
}

class _FakeNotificationPrefsDatasource
    implements UserNotificationPreferencesDatasource {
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

class _FakePushGateway implements PushMessagingGateway {
  @override
  Future<void> configureForegroundPresentation({
    required bool alert,
    required bool badge,
    required bool sound,
  }) async {}

  @override
  Future<void> deleteToken() async {}

  @override
  Future<RemoteMessage?> getInitialMessage() async => null;

  @override
  Stream<RemoteMessage> get onForegroundMessage => const Stream.empty();

  @override
  Stream<RemoteMessage> get onMessageOpenedApp => const Stream.empty();

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();

  @override
  Future<String?> requestPermissionAndGetToken() async => null;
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
    GitHubOrgInfo(id: '1', login: 'acme', avatarUrl: '', role: 'admin'),
  ],
);

Widget _profileHarness({
  required _MockAuthBloc auth,
  required _MockProfileBloc profile,
  required _MockSelectPicture selectPicture,
  required Widget child,
  _FakePushDatasource? pushDatasource,
}) {
  final push = pushDatasource ?? _FakePushDatasource();
  return ProviderScope(
    overrides: [
      profilePushPrefsStoreProvider.overrideWithValue(
        ProfilePushPreferencesStore(push),
      ),
      notificationPreferencesRepositoryProvider.overrideWith(
        (ref) => NotificationPreferencesRepository(
          _FakeNotificationPrefsDatasource(),
        ),
      ),
      pushNotificationCoordinatorProvider.overrideWithValue(
        PushNotificationCoordinator(gateway: _FakePushGateway()),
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
    child: MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: auth),
        BlocProvider<ProfileBloc>.value(value: profile),
      ],
      child: RepositoryProvider<SelectProfilePictureUseCase>.value(
        value: selectPicture,
        child: MaterialApp(home: child),
      ),
    ),
  );
}

void main() {
  late _MockAuthBloc auth;
  late _MockProfileBloc profile;
  late _MockSelectPicture selectPicture;

  setUp(() {
    auth = _MockAuthBloc();
    profile = _MockProfileBloc();
    selectPicture = _MockSelectPicture();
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
        _profileHarness(
          auth: auth,
          profile: profile,
          selectPicture: selectPicture,
          child: const ProfileScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('profile-entry-edit-display-name')),
        findsOneWidget,
      );
      expect(find.text('Edit display name'), findsOneWidget);

      expect(
        find.byKey(const ValueKey('profile-entry-settings')),
        findsOneWidget,
      );
      expect(find.text('Settings'), findsWidgets);

      expect(find.byKey(const ValueKey('profile-entry-plan')), findsOneWidget);
      expect(find.text('Plan & billing'), findsWidgets);

      expect(
        find.byKey(const ValueKey('profile-entry-sign-out')),
        findsOneWidget,
      );
      expect(find.text('Sign out'), findsOneWidget);

      expect(find.byIcon(Icons.person_outline), findsWidgets);
      expect(find.byIcon(Icons.settings_outlined), findsOneWidget);
      expect(find.byIcon(Icons.workspace_premium), findsWidgets);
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
          builder: (_, _) =>
              RepositoryProvider<SelectProfilePictureUseCase>.value(
                value: selectPicture,
                child: MultiBlocProvider(
                  providers: [
                    BlocProvider<AuthBloc>.value(value: auth),
                    BlocProvider<ProfileBloc>.value(value: profile),
                  ],
                  child: const ProfileScreen(),
                ),
              ),
        ),
        GoRoute(
          path: AppRoutePaths.subscriptionManage,
          builder: (_, _) =>
              const Scaffold(body: Text('subscription-settings-screen')),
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

    await tester.ensureVisible(
      find.byKey(const ValueKey('profile-entry-plan')),
    );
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
      _profileHarness(
        auth: auth,
        profile: profile,
        selectPicture: selectPicture,
        child: const ProfileScreen(),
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
      _profileHarness(
        auth: auth,
        profile: profile,
        selectPicture: selectPicture,
        child: const ProfileScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const ValueKey('profile-entry-sign-out')),
    );
    await tester.tap(find.byKey(const ValueKey('profile-entry-sign-out')));
    await tester.pumpAndSettle();

    expect(find.text('Sign out?'), findsOneWidget);
    expect(find.text('Do you want to sign out of DevHub?'), findsOneWidget);
  });

  testWidgets(
    'tapping Settings navigates to notification prefs and does not toggle push',
    (tester) async {
      tester.view.physicalSize = const Size(390, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final push = _FakePushDatasource();
      await tester.pumpWidget(
        _profileHarness(
          auth: auth,
          profile: profile,
          selectPicture: selectPicture,
          pushDatasource: push,
          child: const ProfileScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final settings = find.byKey(const ValueKey('profile-entry-settings'));
      final pushRow = find.byKey(
        const ValueKey('profile-entry-push-notifications'),
      );
      expect(settings, findsOneWidget);
      expect(pushRow, findsOneWidget);

      final switchBefore = tester.widget<SwitchListTile>(
        find.descendant(of: pushRow, matching: find.byType(SwitchListTile)),
      );
      expect(switchBefore.value, isTrue);

      await tester.ensureVisible(settings);
      await tester.tap(settings);
      await tester.pumpAndSettle();

      expect(find.text('Notification preferences'), findsOneWidget);
      expect(push.mergeCount, 0);
      expect(switchBefore.value, isTrue);

      // Dismiss sheet and confirm profile push row is unchanged.
      await tester.tapAt(const Offset(8, 8));
      await tester.pumpAndSettle();

      final switchAfter = tester.widget<SwitchListTile>(
        find.descendant(of: pushRow, matching: find.byType(SwitchListTile)),
      );
      expect(switchAfter.value, isTrue);
      expect(push.mergeCount, 0);
    },
  );

  testWidgets(
    'Settings and Push rows stay separate with no overflow at 390x844',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _profileHarness(
          auth: auth,
          profile: profile,
          selectPicture: selectPicture,
          child: const ProfileScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final settings = find.byKey(const ValueKey('profile-entry-settings'));
      final pushRow = find.byKey(
        const ValueKey('profile-entry-push-notifications'),
      );
      await tester.ensureVisible(settings);
      await tester.ensureVisible(pushRow);

      final settingsBox = tester.getRect(settings);
      final pushBox = tester.getRect(pushRow);
      expect(
        pushBox.top,
        greaterThanOrEqualTo(settingsBox.bottom),
        reason: 'Push row must sit fully below Settings hit area',
      );
      expect(
        pushBox.top - settingsBox.bottom,
        greaterThanOrEqualTo(8),
        reason: 'Settings and Push need vertical separation against mis-taps',
      );

      final errors = <FlutterErrorDetails>[];
      final old = FlutterError.onError;
      FlutterError.onError = errors.add;
      await tester.pump();
      FlutterError.onError = old;
      expect(
        errors.where((e) => e.toString().contains('overflowed')),
        isEmpty,
        reason: 'Profile settings section must not overflow at 390x844',
      );
    },
  );

  testWidgets('Push switch toggles only from its own row', (tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final push = _FakePushDatasource();
    await tester.pumpWidget(
      _profileHarness(
        auth: auth,
        profile: profile,
        selectPicture: selectPicture,
        pushDatasource: push,
        child: const ProfileScreen(),
      ),
    );
    await tester.pumpAndSettle();

    final pushRow = find.byKey(
      const ValueKey('profile-entry-push-notifications'),
    );
    await tester.ensureVisible(pushRow);
    await tester.tap(pushRow);
    await tester.pumpAndSettle();

    expect(push.mergeCount, 1);
    expect(push.lastEnabled, isFalse);
  });

  testWidgets('Push switch keeps optimistic value on offline save failure', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final push = _FakePushDatasource()..throwOnMerge = OfflineSyncFailure();
    await tester.pumpWidget(
      _profileHarness(
        auth: auth,
        profile: profile,
        selectPicture: selectPicture,
        pushDatasource: push,
        child: const ProfileScreen(),
      ),
    );
    await tester.pumpAndSettle();

    final pushRow = find.byKey(
      const ValueKey('profile-entry-push-notifications'),
    );
    await tester.ensureVisible(pushRow);
    await tester.tap(pushRow);
    await tester.pumpAndSettle();

    final switchAfter = tester.widget<SwitchListTile>(
      find.descendant(of: pushRow, matching: find.byType(SwitchListTile)),
    );
    expect(switchAfter.value, isFalse);
    expect(find.textContaining('sync when'), findsOneWidget);
  });

  testWidgets(
    'current organization pushes select organization and back returns',
    (tester) async {
      tester.view.physicalSize = const Size(390, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = GoRouter(
        initialLocation: '/profile-home',
        routes: [
          GoRoute(
            path: '/profile-home',
            builder: (_, _) =>
                RepositoryProvider<SelectProfilePictureUseCase>.value(
                  value: selectPicture,
                  child: MultiBlocProvider(
                    providers: [
                      BlocProvider<AuthBloc>.value(value: auth),
                      BlocProvider<ProfileBloc>.value(value: profile),
                    ],
                    child: const ProfileScreen(),
                  ),
                ),
          ),
          GoRoute(
            path: AppRoutePaths.chooseOrg,
            builder: (_, _) => BlocProvider<AuthBloc>.value(
              value: auth,
              child: const Scaffold(body: Text('select-organization-screen')),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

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

      await tester.tap(find.text('acme'));
      await tester.pumpAndSettle();
      expect(find.text('select-organization-screen'), findsOneWidget);

      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('Current Organization'), findsOneWidget);
    },
  );

  testWidgets('Push switch reverts on real save failure', (tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final push = _FakePushDatasource()..throwOnMerge = PermissionFailure();
    await tester.pumpWidget(
      _profileHarness(
        auth: auth,
        profile: profile,
        selectPicture: selectPicture,
        pushDatasource: push,
        child: const ProfileScreen(),
      ),
    );
    await tester.pumpAndSettle();

    final pushRow = find.byKey(
      const ValueKey('profile-entry-push-notifications'),
    );
    await tester.ensureVisible(pushRow);
    await tester.tap(pushRow);
    await tester.pumpAndSettle();

    final switchAfter = tester.widget<SwitchListTile>(
      find.descendant(of: pushRow, matching: find.byType(SwitchListTile)),
    );
    expect(switchAfter.value, isTrue);
  });
}

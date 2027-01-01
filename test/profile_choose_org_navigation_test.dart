import 'dart:async';

import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/core/routing/app_router.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/notifications/data/notification_preferences_repository.dart';
import 'package:dev_hub/features/notifications/data/user_notification_inbox_datasource.dart';
import 'package:dev_hub/features/notifications/data/user_notification_preferences_datasource.dart';
import 'package:dev_hub/features/notifications/domain/push_messaging_gateway.dart';
import 'package:dev_hub/features/notifications/presentation/providers/notification_providers.dart';
import 'package:dev_hub/features/notifications/presentation/push_notification_coordinator.dart';
import 'package:dev_hub/features/profile/bloc/profile_bloc.dart';
import 'package:dev_hub/features/profile/data/profile_push_preferences_providers.dart';
import 'package:dev_hub/features/profile/data/profile_push_preferences_store.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';
import 'package:dev_hub/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:dev_hub/shared/domain/usecase/select_profile_picture_use_case.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockProfileBloc extends Mock implements ProfileBloc {}

class _MockSelectPicture extends Mock implements SelectProfilePictureUseCase {}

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

class _FakeInbox extends UserNotificationInboxDatasource {
  @override
  Stream<List<InboxNotification>> watch(String uid) => Stream.value(const []);

  @override
  Stream<int> watchUnreadCount(String uid) => Stream.value(0);

  @override
  Future<void> markRead({
    required String uid,
    required String notificationId,
  }) async {}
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
  currentOrganizationId: '1',
  currentOrganizationLogin: 'acme',
  currentRole: 'admin',
  allOrganizations: [
    GitHubOrgInfo(id: '1', login: 'acme', avatarUrl: '', role: 'admin'),
    GitHubOrgInfo(id: '2', login: 'beta', avatarUrl: '', role: 'member'),
  ],
);

void main() {
  late _MockAuthBloc auth;
  late _MockProfileBloc profile;
  late _MockSelectPicture selectPicture;
  late StreamController<AuthState> authStream;
  late ChangeNotifier refresh;

  setUpAll(() {
    registerFallbackValue(AuthOrgVerification(_user()));
  });

  setUp(() {
    auth = _MockAuthBloc();
    profile = _MockProfileBloc();
    selectPicture = _MockSelectPicture();
    authStream = StreamController<AuthState>.broadcast();
    refresh = ChangeNotifier();
    when(() => auth.state).thenReturn(AuthOrgAdminSuccess(_user()));
    when(() => auth.stream).thenAnswer((_) => authStream.stream);
    when(() => auth.add(any())).thenReturn(null);
    when(() => profile.state).thenReturn(ProfileInitial());
    when(() => profile.stream).thenAnswer((_) => const Stream.empty());
  });

  tearDown(() async {
    refresh.dispose();
    await authStream.close();
  });

  Future<void> pumpProfileRouter(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final rootKey = GlobalKey<NavigatorState>();
    final router = createAppRouter(
      rootNavigatorKey: rootKey,
      refreshListenable: refresh,
      isSignedIn: () => true,
      isSessionReady: () => true,
      initialLocation: AppRoutePaths.homeProfile,
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profilePushPrefsStoreProvider.overrideWithValue(
            ProfilePushPreferencesStore(_FakePushDatasource()),
          ),
          notificationPreferencesRepositoryProvider.overrideWith(
            (ref) => NotificationPreferencesRepository(
              _FakeNotificationPrefsDatasource(),
            ),
          ),
          pushNotificationCoordinatorProvider.overrideWithValue(
            PushNotificationCoordinator(gateway: _FakePushGateway()),
          ),
          notificationInboxDatasourceProvider.overrideWithValue(_FakeInbox()),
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
            child: MaterialApp.router(routerConfig: router),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'profile current organization opens select organization instead of splash',
    (tester) async {
      await pumpProfileRouter(tester);

      expect(find.text('Current Organization'), findsOneWidget);
      final switchFinder = find.textContaining('Tap to switch organization');
      expect(switchFinder, findsOneWidget);
      await tester.ensureVisible(switchFinder);
      await tester.tap(switchFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Select Organization'), findsOneWidget);
      expect(find.text('Choose Your Organization'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    },
  );

  testWidgets(
    'select organization stays open when auth refresh drops route extra',
    (tester) async {
      await pumpProfileRouter(tester);

      final switchFinder = find.textContaining('Tap to switch organization');
      await tester.ensureVisible(switchFinder);
      await tester.tap(switchFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Select Organization'), findsOneWidget);

      when(() => auth.state).thenReturn(AuthOrgVerifying(_user()));
      authStream.add(AuthOrgVerifying(_user()));
      refresh.notifyListeners();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Select Organization'), findsOneWidget);
      expect(find.text('Choose Your Organization'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.text('Current Organization'), findsNothing);
    },
  );
}

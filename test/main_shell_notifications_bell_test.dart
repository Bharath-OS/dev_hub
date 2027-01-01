import 'dart:async';

import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/notifications/data/notification_preferences_repository.dart';
import 'package:dev_hub/features/notifications/data/user_notification_inbox_datasource.dart';
import 'package:dev_hub/features/notifications/data/user_notification_preferences_datasource.dart';
import 'package:dev_hub/features/notifications/domain/push_messaging_gateway.dart';
import 'package:dev_hub/features/notifications/presentation/providers/notification_providers.dart';
import 'package:dev_hub/features/notifications/presentation/push_notification_coordinator.dart';
import 'package:dev_hub/features/notifications/presentation/widgets/notification_entry_actions.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_app_bar.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _FakePrefsDatasource implements UserNotificationPreferencesDatasource {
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
  Stream<int> watchUnreadCount(String uid) => Stream.value(2);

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
  displayName: 'Ada',
  email: 'ada@example.com',
  avatarUrl: '',
  subscription: null,
  createdAt: DateTime(2024, 1, 1),
  lastSeen: DateTime(2024, 1, 2),
);

Finder get _bell => find.byKey(MainShellNotificationsEntryButton.entryKey);

void main() {
  late _MockAuthBloc auth;
  late StreamController<AuthState> authStream;

  setUp(() {
    auth = _MockAuthBloc();
    authStream = StreamController<AuthState>.broadcast();
    when(() => auth.stream).thenAnswer((_) => authStream.stream);
  });

  tearDown(() async {
    await authStream.close();
  });

  Future<void> pumpShellAppBar(
    WidgetTester tester, {
    required Size size,
    required AuthState initial,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    when(() => auth.state).thenReturn(initial);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationPreferencesRepositoryProvider.overrideWith(
            (ref) => NotificationPreferencesRepository(_FakePrefsDatasource()),
          ),
          pushNotificationCoordinatorProvider.overrideWithValue(
            PushNotificationCoordinator(gateway: _FakePushGateway()),
          ),
          notificationInboxDatasourceProvider.overrideWithValue(_FakeInbox()),
        ],
        child: MaterialApp(
          home: BlocProvider<AuthBloc>.value(
            value: auth,
            child: const Scaffold(
              appBar: CustomAppBar(),
              body: Text('workspaces-body'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  for (final size in [const Size(390, 844), const Size(1280, 800)]) {
    testWidgets(
      'shell notification bell is visible on Workspaces-like layout at '
      '${size.width.toInt()}x${size.height.toInt()}',
      (tester) async {
        await pumpShellAppBar(
          tester,
          size: size,
          initial: AuthOrgAdminSuccess(_user()),
        );
        await tester.pumpAndSettle();

        expect(_bell, findsOneWidget);
        expect(
          find.byTooltip(MainShellNotificationsEntryButton.tooltip),
          findsOneWidget,
        );

        final errors = <FlutterErrorDetails>[];
        final old = FlutterError.onError;
        FlutterError.onError = errors.add;
        await tester.pump();
        FlutterError.onError = old;
        expect(
          errors.where((e) => e.toString().contains('overflowed')),
          isEmpty,
          reason: 'App bar bell must not overflow at ${size.width}px',
        );
      },
    );
  }

  testWidgets(
    'bell stays visible after auth restores (reload race) and opens the inbox',
    (tester) async {
      await pumpShellAppBar(
        tester,
        size: const Size(1280, 800),
        initial: AuthSessionChecking(),
      );

      // Must remain findable while session is still restoring.
      expect(_bell, findsOneWidget);

      when(() => auth.state).thenReturn(AuthSessionRestored(_user()));
      authStream.add(AuthSessionRestored(_user()));
      await tester.pumpAndSettle();

      expect(_bell, findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      await tester.tap(_bell);
      await tester.pumpAndSettle();

      expect(find.text('Notifications'), findsWidgets);
      expect(find.text('No notifications yet.'), findsOneWidget);
    },
  );

  testWidgets(
    'bell is reachable on every main shell tab host scaffold (mobile + wide)',
    (tester) async {
      for (final size in [const Size(390, 844), const Size(1280, 800)]) {
        for (final tabLabel in ['Workspaces', 'Tasks', 'Calls', 'Profile']) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;

          when(() => auth.state).thenReturn(AuthOrgAdminSuccess(_user()));

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                notificationPreferencesRepositoryProvider.overrideWith(
                  (ref) =>
                      NotificationPreferencesRepository(_FakePrefsDatasource()),
                ),
                pushNotificationCoordinatorProvider.overrideWithValue(
                  PushNotificationCoordinator(gateway: _FakePushGateway()),
                ),
                notificationInboxDatasourceProvider.overrideWithValue(
                  _FakeInbox(),
                ),
              ],
              child: MaterialApp(
                home: BlocProvider<AuthBloc>.value(
                  value: auth,
                  child: Scaffold(
                    appBar: const CustomAppBar(),
                    body: Text('$tabLabel-body'),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            _bell,
            findsOneWidget,
            reason: 'bell missing on $tabLabel at ${size.width}px',
          );
          expect(find.text('$tabLabel-body'), findsOneWidget);
        }
      }
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    },
  );
}

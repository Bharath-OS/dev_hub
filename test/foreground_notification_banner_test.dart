import 'dart:async';

import 'package:dev_hub/features/notifications/domain/push_messaging_gateway.dart';
import 'package:dev_hub/features/notifications/presentation/providers/notification_providers.dart';
import 'package:dev_hub/features/notifications/presentation/push_notification_coordinator.dart';
import 'package:dev_hub/features/notifications/presentation/widgets/notification_host.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeGateway implements PushMessagingGateway {
  final _foreground = StreamController<RemoteMessage>.broadcast();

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
  Stream<RemoteMessage> get onForegroundMessage => _foreground.stream;

  @override
  Stream<RemoteMessage> get onMessageOpenedApp => const Stream.empty();

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();

  @override
  Future<String?> requestPermissionAndGetToken() async => null;

  void emitForeground(RemoteMessage message) => _foreground.add(message);

  Future<void> dispose() => _foreground.close();
}

void main() {
  testWidgets(
    'foreground task banner lays out above the navigator without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final gateway = _FakeGateway();
      addTearDown(gateway.dispose);
      final coordinator = PushNotificationCoordinator(gateway: gateway);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            pushNotificationCoordinatorProvider.overrideWithValue(coordinator),
          ],
          child: MaterialApp(
            builder: (context, child) =>
                NotificationHost(child: child ?? const SizedBox.shrink()),
            home: const Scaffold(body: Text('home')),
          ),
        ),
      );
      await tester.pump();

      gateway.emitForeground(
        const RemoteMessage(
          data: {
            'type': 'task_completed',
            'workspaceId': 'ws1',
            'teamId': '3',
            'taskId': '12',
          },
          notification: RemoteNotification(
            title: 'Task completed',
            body: 'Ada completed: Fix the overflowing notification banner',
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const Key('foreground_notification_banner')),
        findsOneWidget,
      );
      expect(find.text('Task completed'), findsOneWidget);

      final banner = tester.getRect(
        find.byKey(const Key('foreground_notification_banner')),
      );
      expect(banner.width, lessThanOrEqualTo(390));
      expect(banner.left, greaterThanOrEqualTo(0));
      expect(banner.right, lessThanOrEqualTo(390));

      await tester.tap(find.byIcon(Icons.close));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const Key('foreground_notification_banner')),
        findsNothing,
      );
    },
  );
}

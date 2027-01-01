import 'dart:async';

import 'package:dev_hub/features/notifications/domain/notification_preferences.dart';
import 'package:dev_hub/features/notifications/domain/notification_route_dispatcher.dart';
import 'package:dev_hub/features/notifications/domain/notification_route_intent.dart';
import 'package:dev_hub/features/notifications/domain/push_messaging_gateway.dart';
import 'package:dev_hub/features/notifications/presentation/push_notification_coordinator.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeGateway implements PushMessagingGateway {
  RemoteMessage? initial;
  final _opened = StreamController<RemoteMessage>.broadcast();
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
  Future<RemoteMessage?> getInitialMessage() async => initial;

  @override
  Stream<RemoteMessage> get onForegroundMessage => _foreground.stream;

  @override
  Stream<RemoteMessage> get onMessageOpenedApp => _opened.stream;

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();

  @override
  Future<String?> requestPermissionAndGetToken() async => null;

  void emitOpened(RemoteMessage message) => _opened.add(message);

  void emitForeground(RemoteMessage message) => _foreground.add(message);

  Future<void> dispose() async {
    await _opened.close();
    await _foreground.close();
  }
}

class _RecordingDispatcher implements NotificationRouteDispatcher {
  final List<NotificationRouteIntent> intents = [];

  @override
  Future<void> dispatch(NotificationRouteIntent intent) async {
    intents.add(intent);
  }
}

RemoteMessage _message(Map<String, String> data) {
  return RemoteMessage(
    data: data,
    messageId: 'test-${data['type'] ?? 'unknown'}',
  );
}

void main() {
  test('buffers intent until dispatcher is bound (cold start)', () async {
    final gateway = _FakeGateway();
    gateway.initial = _message({
      'type': 'chat_message',
      'workspaceId': 'ws1',
      'teamId': '9',
    });
    final coordinator = PushNotificationCoordinator(gateway: gateway);

    await coordinator.start();
    expect(coordinator.pendingIntent, isA<ChatNotificationIntent>());

    final dispatcher = _RecordingDispatcher();
    coordinator.bindDispatcher(dispatcher);

    expect(dispatcher.intents, hasLength(1));
    expect(coordinator.pendingIntent, isNull);
    await gateway.dispose();
  });

  test('opened-app message dispatches when dispatcher already bound', () async {
    final gateway = _FakeGateway();
    final coordinator = PushNotificationCoordinator(gateway: gateway);
    final dispatcher = _RecordingDispatcher();
    coordinator.bindDispatcher(dispatcher);

    await coordinator.start();
    gateway.emitOpened(
      _message({
        'type': 'task_completed',
        'workspaceId': 'ws1',
        'teamId': '3',
        'taskId': '12',
      }),
    );
    await Future<void>.delayed(Duration.zero);

    expect(dispatcher.intents.single, isA<TaskNotificationIntent>());
    await gateway.dispose();
  });

  test('malformed payload does not dispatch', () async {
    final gateway = _FakeGateway();
    final coordinator = PushNotificationCoordinator(gateway: gateway);
    final dispatcher = _RecordingDispatcher();
    coordinator.bindDispatcher(dispatcher);

    await coordinator.start();
    gateway.emitOpened(_message({'workspaceId': 'ws1'}));
    await Future<void>.delayed(Duration.zero);

    expect(dispatcher.intents, isEmpty);
    await gateway.dispose();
  });

  test('foreground delivery respects notification preferences', () async {
    final gateway = _FakeGateway();
    final coordinator = PushNotificationCoordinator(gateway: gateway);
    coordinator.updateForegroundPreferences(
      const NotificationPreferences(
        pushEnabled: true,
        mutedTeamChatKeys: {'ws1|9'},
      ),
    );

    var foregroundCount = 0;
    coordinator.onForegroundPayload = (_) => foregroundCount++;

    await coordinator.start();
    gateway.emitForeground(
      _message({'type': 'chat_message', 'workspaceId': 'ws1', 'teamId': '9'}),
    );
    await Future<void>.delayed(Duration.zero);
    expect(foregroundCount, 0);

    gateway.emitForeground(
      _message({'type': 'chat_message', 'workspaceId': 'ws1', 'teamId': '10'}),
    );
    await Future<void>.delayed(Duration.zero);
    expect(foregroundCount, 1);
    await gateway.dispose();
  });

  test('signed-out tap stays pending until a dispatcher is bound', () async {
    final gateway = _FakeGateway();
    final coordinator = PushNotificationCoordinator(gateway: gateway);
    await coordinator.start();
    gateway.emitOpened(
      _message({'type': 'announcement', 'workspaceId': 'ws1'}),
    );
    await Future<void>.delayed(Duration.zero);
    expect(coordinator.pendingIntent, isA<AnnouncementNotificationIntent>());

    final dispatcher = _RecordingDispatcher();
    coordinator.bindDispatcher(dispatcher);
    expect(dispatcher.intents.single, isA<AnnouncementNotificationIntent>());
    await gateway.dispose();
  });

  test('foreground incoming_call dispatches to open ringing UI', () async {
    final gateway = _FakeGateway();
    final coordinator = PushNotificationCoordinator(gateway: gateway);
    final dispatcher = _RecordingDispatcher();
    coordinator.bindDispatcher(dispatcher);

    await coordinator.start();
    gateway.emitForeground(
      _message({
        'type': 'incoming_call',
        'workspaceId': 'ws1',
        'teamId': '3',
        'callId': 'call-9',
      }),
    );
    await Future<void>.delayed(Duration.zero);

    expect(dispatcher.intents.single, isA<IncomingCallNotificationIntent>());
    await gateway.dispose();
  });
}

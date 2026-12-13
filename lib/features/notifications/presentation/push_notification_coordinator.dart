import 'package:dev_hub/features/notifications/domain/notification_payload_parser.dart';
import 'package:dev_hub/features/notifications/domain/notification_route_dispatcher.dart';
import 'package:dev_hub/features/notifications/domain/notification_route_intent.dart';
import 'package:dev_hub/features/notifications/domain/push_messaging_gateway.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class PushNotificationCoordinator {
  PushNotificationCoordinator({
    required PushMessagingGateway gateway,
    NotificationPayloadParser? parser,
  })  : _gateway = gateway,
        _parser = parser ?? const NotificationPayloadParser();

  final PushMessagingGateway _gateway;
  final NotificationPayloadParser _parser;

  NotificationRouteDispatcher? _dispatcher;
  NotificationRouteIntent? _pendingIntent;
  bool _started = false;

  NotificationRouteIntent? get pendingIntent => _pendingIntent;

  void bindDispatcher(NotificationRouteDispatcher dispatcher) {
    _dispatcher = dispatcher;
    final pending = _pendingIntent;
    if (pending != null) {
      _pendingIntent = null;
      _dispatch(pending);
    }
  }

  Future<void> start() async {
    if (_started) return;
    _started = true;

    final initial = await _gateway.getInitialMessage();
    if (initial != null) {
      _handleOpenedMessage(initial);
    }

    _gateway.onMessageOpenedApp.listen(_handleOpenedMessage);
    _gateway.onForegroundMessage.listen((message) {
      debugPrint(
        'FCM foreground message: ${message.notification?.title ?? message.data['type']}',
      );
    });
  }

  void _handleOpenedMessage(RemoteMessage message) {
    final intent = _parser.parse(message.data);
    if (intent == null) return;
    _dispatch(intent);
  }

  void _dispatch(NotificationRouteIntent intent) {
    final dispatcher = _dispatcher;
    if (dispatcher == null) {
      _pendingIntent = intent;
      return;
    }
    dispatcher.dispatch(intent);
  }

  void clearPending() => _pendingIntent = null;
}
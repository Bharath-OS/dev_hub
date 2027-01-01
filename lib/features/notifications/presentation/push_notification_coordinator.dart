import 'package:dev_hub/features/notifications/domain/notification_preferences.dart';
import 'package:dev_hub/features/notifications/domain/notification_payload_parser.dart';
import 'package:dev_hub/features/notifications/domain/notification_route_dispatcher.dart';
import 'package:dev_hub/features/notifications/domain/notification_route_intent.dart';
import 'package:dev_hub/features/notifications/domain/push_messaging_gateway.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class PushNotificationCoordinator {
  PushNotificationCoordinator({
    required this.gateway,
    NotificationPayloadParser? parser,
  }) : _parser = parser ?? const NotificationPayloadParser();

  final PushMessagingGateway gateway;
  final NotificationPayloadParser _parser;

  NotificationRouteDispatcher? _dispatcher;
  NotificationRouteIntent? _pendingIntent;
  bool _started = false;
  NotificationPreferences _foregroundPreferences =
      const NotificationPreferences();

  /// Optional hook for tests to observe foreground payloads that pass [allowsPayload].
  void Function(Map<String, dynamic> data)? onForegroundPayload;

  /// In-app banner for a foreground notification. Incoming calls are not sent here.
  void Function(RemoteMessage message, NotificationRouteIntent intent)?
  onForegroundBanner;

  NotificationRouteIntent? get pendingIntent => _pendingIntent;

  NotificationPreferences get foregroundPreferences => _foregroundPreferences;

  void updateForegroundPreferences(NotificationPreferences preferences) {
    _foregroundPreferences = preferences;
  }

  void bindDispatcher(NotificationRouteDispatcher dispatcher) {
    _dispatcher = dispatcher;
    final pending = _pendingIntent;
    if (pending != null) {
      _pendingIntent = null;
      _dispatch(pending);
    }
  }

  /// Signed-out sessions keep the pending intent until the next sign-in.
  void unbindDispatcher() {
    _dispatcher = null;
  }

  Future<void> dispatchIntent(NotificationRouteIntent intent) async {
    _dispatch(intent);
  }

  Future<void> start() async {
    if (_started) return;
    _started = true;

    final initial = await gateway.getInitialMessage();
    if (initial != null) {
      _handleOpenedMessage(initial);
    }

    gateway.onMessageOpenedApp.listen(_handleOpenedMessage);
    gateway.onForegroundMessage.listen((message) {
      if (!_foregroundPreferences.allowsPayload(message.data)) {
        return;
      }
      onForegroundPayload?.call(message.data);
      debugPrint(
        'FCM foreground message: ${message.notification?.title ?? message.data['type']}',
      );
      // Incoming calls must open the ringing UI even while the app is foregrounded
      // (system tray notifications are not shown in foreground).
      final intent = _parser.parse(message.data);
      if (intent == null) return;
      if (intent is IncomingCallNotificationIntent) {
        _dispatch(intent);
        return;
      }
      onForegroundBanner?.call(message, intent);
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

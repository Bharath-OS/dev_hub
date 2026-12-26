import 'package:dev_hub/features/notifications/domain/push_messaging_gateway.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class FirebasePushMessagingGateway implements PushMessagingGateway {
  static const String _vapidKey = String.fromEnvironment(
    'FIREBASE_VAPID_KEY',
    defaultValue: '',
  );

  FirebasePushMessagingGateway({FirebaseMessaging? messaging})
    : _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _messaging;

  @override
  Future<void> configureForegroundPresentation({
    required bool alert,
    required bool badge,
    required bool sound,
  }) {
    return _messaging.setForegroundNotificationPresentationOptions(
      alert: alert,
      badge: badge,
      sound: sound,
    );
  }

  @override
  Future<void> deleteToken() async {
    try {
      await _messaging.deleteToken();
    } catch (error, stack) {
      debugPrint('FCM: deleteToken failed: $error\n$stack');
    }
  }

  @override
  Future<RemoteMessage?> getInitialMessage() => _messaging.getInitialMessage();

  @override
  Stream<RemoteMessage> get onForegroundMessage => FirebaseMessaging.onMessage;

  @override
  Stream<RemoteMessage> get onMessageOpenedApp =>
      FirebaseMessaging.onMessageOpenedApp;

  @override
  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;

  @override
  Future<String?> requestPermissionAndGetToken() async {
    if (kIsWeb && _vapidKey.trim().isEmpty) {
      debugPrint(
        'FCM web: FIREBASE_VAPID_KEY not set; skipping web push token',
      );
      return null;
    }
    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        debugPrint('FCM: notification permission denied');
        return null;
      }

      await configureForegroundPresentation(
        alert: true,
        badge: true,
        sound: true,
      );
      final token = kIsWeb
          ? await _messaging.getToken(vapidKey: _vapidKey)
          : await _messaging.getToken();
      debugPrint(
        'FCM: token ${token == null ? "unavailable" : "received (${token.length} chars)"}',
      );
      return token;
    } catch (error, stack) {
      debugPrint('FCM: failed to get token: $error\n$stack');
      return null;
    }
  }
}

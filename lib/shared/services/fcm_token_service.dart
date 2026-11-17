import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Requests notification permission and returns the device FCM token.
///
/// Returns null when permission is denied or the platform cannot provide a
/// token (e.g. simulator without APNs). Callers should treat null as
/// non-fatal — the user can still use the app without push.
class FcmTokenService {
  FcmTokenService({FirebaseMessaging? messaging})
      : _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _messaging;

  /// Request permission (iOS / Android 13+) and fetch the registration token.
  Future<String?> requestPermissionAndGetToken() async {
    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      final status = settings.authorizationStatus;
      if (status == AuthorizationStatus.denied) {
        debugPrint('FCM: notification permission denied');
        return null;
      }

      await _messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      final token = await _messaging.getToken();
      debugPrint(
        'FCM: token ${token == null ? "unavailable" : "received (${token.length} chars)"}',
      );
      return token;
    } catch (error, stack) {
      debugPrint('FCM: failed to get token: $error\n$stack');
      return null;
    }
  }

  /// Emits a new token whenever FCM rotates it.
  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;
}

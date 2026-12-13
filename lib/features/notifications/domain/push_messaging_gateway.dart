import 'package:firebase_messaging/firebase_messaging.dart';

/// Abstraction over FCM so routing, tests, and future platforms stay decoupled.
abstract class PushMessagingGateway {
  Future<String?> requestPermissionAndGetToken();

  Stream<String> get onTokenRefresh;

  Future<void> deleteToken();

  Stream<RemoteMessage> get onForegroundMessage;

  Stream<RemoteMessage> get onMessageOpenedApp;

  Future<RemoteMessage?> getInitialMessage();

  Future<void> configureForegroundPresentation({
    required bool alert,
    required bool badge,
    required bool sound,
  });
}
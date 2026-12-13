import 'package:dev_hub/features/notifications/data/firebase_push_messaging_gateway.dart';
import 'package:dev_hub/features/notifications/domain/push_messaging_gateway.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

/// Back-compat name for auth wiring; delegates to [PushMessagingGateway].
class FcmTokenService implements PushMessagingGateway {
  FcmTokenService({PushMessagingGateway? gateway})
      : _gateway = gateway ?? FirebasePushMessagingGateway();

  final PushMessagingGateway _gateway;

  @override
  Future<void> configureForegroundPresentation({
    required bool alert,
    required bool badge,
    required bool sound,
  }) =>
      _gateway.configureForegroundPresentation(
        alert: alert,
        badge: badge,
        sound: sound,
      );

  @override
  Future<void> deleteToken() => _gateway.deleteToken();

  @override
  Future<RemoteMessage?> getInitialMessage() => _gateway.getInitialMessage();

  @override
  Stream<RemoteMessage> get onForegroundMessage => _gateway.onForegroundMessage;

  @override
  Stream<RemoteMessage> get onMessageOpenedApp => _gateway.onMessageOpenedApp;

  @override
  Stream<String> get onTokenRefresh => _gateway.onTokenRefresh;

  @override
  Future<String?> requestPermissionAndGetToken() =>
      _gateway.requestPermissionAndGetToken();
}

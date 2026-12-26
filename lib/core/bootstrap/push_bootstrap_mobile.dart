import 'package:dev_hub/features/notifications/push_background_handler.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

void configurePushMessaging() {
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
}

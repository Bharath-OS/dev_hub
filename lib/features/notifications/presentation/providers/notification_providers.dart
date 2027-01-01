import 'package:dev_hub/features/chat/data/team_chat_read_datasource.dart';
import 'package:dev_hub/features/notifications/data/firebase_push_messaging_gateway.dart';
import 'package:dev_hub/features/notifications/data/notification_deep_link_resolver.dart';
import 'package:dev_hub/features/notifications/data/user_notification_inbox_datasource.dart';
import 'package:dev_hub/features/notifications/domain/notification_deep_link_resolver.dart';
import 'package:dev_hub/features/notifications/data/notification_preferences_repository.dart';
import 'package:dev_hub/features/notifications/data/user_notification_preferences_datasource.dart';
import 'package:dev_hub/features/notifications/domain/notification_payload_parser.dart';
import 'package:dev_hub/features/notifications/domain/push_messaging_gateway.dart';
import 'package:dev_hub/features/notifications/presentation/push_notification_coordinator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final rootNavigatorKeyProvider = Provider<GlobalKey<NavigatorState>>(
  (ref) => GlobalKey<NavigatorState>(),
);

final pushMessagingGatewayProvider = Provider<PushMessagingGateway>(
  (ref) => FirebasePushMessagingGateway(),
);

final notificationPayloadParserProvider = Provider<NotificationPayloadParser>(
  (ref) => const NotificationPayloadParser(),
);

final userNotificationPreferencesDatasourceProvider =
    Provider<UserNotificationPreferencesDatasource>(
      (ref) => UserNotificationPreferencesDatasourceImpl(),
    );

final notificationPreferencesRepositoryProvider =
    Provider<NotificationPreferencesRepository>(
      (ref) => NotificationPreferencesRepository(
        ref.watch(userNotificationPreferencesDatasourceProvider),
      ),
    );

final notificationDeepLinkResolverProvider =
    Provider<NotificationDeepLinkResolver>(
      (ref) => FirestoreNotificationDeepLinkResolver(),
    );

final notificationInboxDatasourceProvider =
    Provider<UserNotificationInboxDatasource>(
      (ref) => UserNotificationInboxDatasource(),
    );

final teamChatReadDatasourceProvider = Provider<TeamChatReadDatasource>(
  (ref) => TeamChatReadDatasource(),
);

final pushNotificationCoordinatorProvider =
    Provider<PushNotificationCoordinator>(
      (ref) => PushNotificationCoordinator(
        gateway: ref.watch(pushMessagingGatewayProvider),
        parser: ref.watch(notificationPayloadParserProvider),
      ),
    );

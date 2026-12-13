import 'package:dev_hub/features/notifications/domain/notification_route_intent.dart';

/// Dispatches a notification tap to in-app navigation (Navigator today, go_router later).
abstract class NotificationRouteDispatcher {
  Future<void> dispatch(NotificationRouteIntent intent);
}
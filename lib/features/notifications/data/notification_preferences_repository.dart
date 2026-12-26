import 'package:dev_hub/features/notifications/data/user_notification_preferences_datasource.dart';
import 'package:dev_hub/features/notifications/domain/notification_preferences.dart';

class NotificationPreferencesRepository {
  final UserNotificationPreferencesDatasource _datasource;

  NotificationPreferencesRepository(this._datasource);

  Future<NotificationPreferences> load(String userId) async {
    final fields = await _datasource.readUserFields(userId);
    return NotificationPreferences.fromUserFields(fields);
  }

  Future<void> setTeamChatMuted({
    required String userId,
    required String workspaceId,
    required String teamId,
    required bool muted,
  }) async {
    final current = await load(userId);
    final key = NotificationPreferences.teamChatKey(
      workspaceId: workspaceId,
      teamId: teamId,
    );
    final nextKeys = {...current.mutedTeamChatKeys};
    if (muted) {
      nextKeys.add(key);
    } else {
      nextKeys.remove(key);
    }
    final updated = current.copyWith(mutedTeamChatKeys: nextKeys);
    await _datasource.mergeUserFields(userId, updated.toUserFields());
  }

  Future<void> setPushEnabled({
    required String userId,
    required bool enabled,
  }) async {
    final current = await load(userId);
    final updated = current.copyWith(pushEnabled: enabled);
    await _datasource.mergeUserFields(userId, updated.toUserFields());
  }
}

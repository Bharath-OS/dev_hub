import 'package:dev_hub/features/notifications/domain/notification_preferences.dart';

/// Reads/writes push preference fields on `Users/{uid}` for the profile screen.
abstract interface class ProfilePushPreferencesDatasource {
  Future<Map<String, dynamic>?> readUserFields(String userId);

  Future<void> mergeUserFields(String userId, Map<String, dynamic> fields);
}

class ProfilePushPreferencesStore {
  final ProfilePushPreferencesDatasource _datasource;

  ProfilePushPreferencesStore(this._datasource);

  Future<bool> loadPushEnabled(String userId) async {
    final fields = await _datasource.readUserFields(userId);
    return NotificationPreferences.fromUserFields(fields).pushEnabled;
  }

  Future<void> savePushEnabled(String userId, {required bool enabled}) async {
    final current = NotificationPreferences.fromUserFields(
      await _datasource.readUserFields(userId),
    );
    final updated = current.copyWith(pushEnabled: enabled);
    await _datasource.mergeUserFields(userId, updated.toUserFields());
  }
}

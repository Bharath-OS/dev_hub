import 'package:dev_hub/features/profile/data/firestore_profile_push_preferences_datasource.dart';
import 'package:dev_hub/features/profile/data/profile_push_preferences_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// DI for profile push preference persistence (Firestore-backed store).
final profilePushPrefsStoreProvider = Provider<ProfilePushPreferencesStore>(
  (ref) =>
      ProfilePushPreferencesStore(FirestoreProfilePushPreferencesDatasource()),
);

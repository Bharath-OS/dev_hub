import 'package:dev_hub/features/profile/data/profile_push_preferences_store.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakePrefsDatasource implements ProfilePushPreferencesDatasource {
  final Map<String, Map<String, dynamic>> docs = {};

  @override
  Future<Map<String, dynamic>?> readUserFields(String userId) async =>
      docs[userId];

  @override
  Future<void> mergeUserFields(
    String userId,
    Map<String, dynamic> fields,
  ) async {
    docs[userId] = {...?docs[userId], ...fields};
  }
}

void main() {
  test('loads default push enabled when user doc missing', () async {
    final ds = _FakePrefsDatasource();
    final store = ProfilePushPreferencesStore(ds);
    expect(await store.loadPushEnabled('u1'), isTrue);
  });

  test('persists push disabled flag', () async {
    final ds = _FakePrefsDatasource();
    final store = ProfilePushPreferencesStore(ds);
    await store.savePushEnabled('u1', enabled: false);
    expect(await store.loadPushEnabled('u1'), isFalse);
    await store.savePushEnabled('u1', enabled: true);
    expect(await store.loadPushEnabled('u1'), isTrue);
  });
}
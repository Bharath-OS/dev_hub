import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/core/utils/with_write_timeout.dart';
import 'package:dev_hub/features/profile/data/profile_push_preferences_store.dart';

class FirestoreProfilePushPreferencesDatasource
    implements ProfilePushPreferencesDatasource {
  final FirebaseFirestore _firestore;

  FirestoreProfilePushPreferencesDatasource({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<Map<String, dynamic>?> readUserFields(String userId) async {
    final snap = await _firestore.collection('Users').doc(userId).get();
    return snap.data();
  }

  @override
  Future<void> mergeUserFields(
    String userId,
    Map<String, dynamic> fields,
  ) async {
    await withWriteTimeout(
      () => _firestore
          .collection('Users')
          .doc(userId)
          .set(fields, SetOptions(merge: true)),
    );
  }
}

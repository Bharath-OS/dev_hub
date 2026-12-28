import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/core/utils/with_write_timeout.dart';

abstract interface class UserNotificationPreferencesDatasource {
  Future<Map<String, dynamic>?> readUserFields(String userId);

  Future<void> mergeUserFields(
    String userId,
    Map<String, dynamic> fields,
  );
}

class UserNotificationPreferencesDatasourceImpl
    implements UserNotificationPreferencesDatasource {
  final FirebaseFirestore _firestore;

  UserNotificationPreferencesDatasourceImpl({FirebaseFirestore? firestore})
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
      () => _firestore.collection('Users').doc(userId).set(
            fields,
            SetOptions(merge: true),
          ),
    );
  }
}
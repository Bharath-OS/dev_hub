import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';

class UserBillingFirestoreDatasource {
  final FirebaseFirestore? _firestore;
  final Stream<UserBillingSnapshot>? _billingStreamOverride;

  UserBillingFirestoreDatasource({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _billingStreamOverride = null;

  UserBillingFirestoreDatasource.forStream(Stream<UserBillingSnapshot> stream)
    : _firestore = null,
      _billingStreamOverride = stream;

  Stream<UserBillingSnapshot> watchBilling(String firebaseUid) {
    final override = _billingStreamOverride;
    if (override != null) {
      return override;
    }
    return _firestore!.collection('Users').doc(firebaseUid).snapshots().map((
      snap,
    ) {
      final data = snap.data();
      if (data == null) {
        return UserBillingSnapshot.free();
      }
      SubscriptionInfo? subscription;
      final subRaw = data['subscription'];
      if (subRaw is Map) {
        subscription = SubscriptionInfo.fromMap(
          Map<String, dynamic>.from(subRaw),
        );
      }
      final count = (data['workspacesCreatedCount'] as num?)?.toInt() ?? 0;
      return UserBillingSnapshot.fromUserFields(
        subscription: subscription,
        workspacesCreatedCount: count,
      );
    });
  }
}

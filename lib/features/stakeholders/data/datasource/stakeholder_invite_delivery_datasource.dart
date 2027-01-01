import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/core/utils/firestore_time.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_invite_delivery.dart';

abstract interface class StakeholderInviteDeliveryDatasource {
  Stream<List<StakeholderInviteDelivery>> watchDeliveries({
    required String workspaceId,
  });
}

class StakeholderInviteDeliveryDatasourceImpl
    implements StakeholderInviteDeliveryDatasource {
  final FirebaseFirestore _firestore;

  StakeholderInviteDeliveryDatasourceImpl({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _col(String workspaceId) {
    return _firestore
        .collection('Workspaces')
        .doc(workspaceId)
        .collection('StakeholderInviteDeliveries');
  }

  @override
  Stream<List<StakeholderInviteDelivery>> watchDeliveries({
    required String workspaceId,
  }) {
    return _col(workspaceId).snapshots().map((snap) {
      return snap.docs.map((doc) {
        final data = doc.data();
        final updatedAt = data['updatedAt'];
        return StakeholderInviteDelivery(
          stakeholderId: doc.id,
          status: StakeholderInviteDelivery.parseStatus(
            data['status'] as String?,
          ),
          reason: (data['reason'] as String?)?.trim(),
          email: (data['email'] as String?)?.trim(),
          updatedAt: readFirestoreDateTime(updatedAt),
        );
      }).toList();
    });
  }
}

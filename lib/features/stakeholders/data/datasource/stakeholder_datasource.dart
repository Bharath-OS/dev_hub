import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/features/stakeholders/data/model/stakeholder_model.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_invite_token.dart';

abstract interface class StakeholderDatasource {
  Stream<List<StakeholderModel>> watchStakeholders({
    required String workspaceId,
  });

  Future<void> inviteStakeholders({
    required String workspaceId,
    required String workspaceName,
    required String invitedByUid,
    String invitedByDisplayName = '',
    required List<String> emails,
  });

  Future<void> reinviteStakeholder({
    required String workspaceId,
    required String stakeholderId,
  });

  Future<void> resendStakeholderInvite({
    required String workspaceId,
    required String stakeholderId,
  });

  Future<void> revokeStakeholderInvite({
    required String workspaceId,
    required String stakeholderId,
  });
}

class StakeholderDatasourceImpl implements StakeholderDatasource {
  final FirebaseFirestore _firestore;

  StakeholderDatasourceImpl({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _col(String workspaceId) {
    return _firestore
        .collection('Workspaces')
        .doc(workspaceId)
        .collection('Stakeholders');
  }

  @override
  Stream<List<StakeholderModel>> watchStakeholders({
    required String workspaceId,
  }) {
    return _col(workspaceId).snapshots().map((snap) {
      final models = snap.docs
          .map((d) => StakeholderModel.fromFirestore(d.id, d.data()))
          .toList();
      models.sort((a, b) => b.invitedAt.compareTo(a.invitedAt));
      return models;
    });
  }

  @override
  Future<void> inviteStakeholders({
    required String workspaceId,
    required String workspaceName,
    required String invitedByUid,
    String invitedByDisplayName = '',
    required List<String> emails,
  }) async {
    final batch = _firestore.batch();
    final col = _col(workspaceId);
    final now = Timestamp.now();
    final invitedBy = <String, dynamic>{
      'firebaseUid': invitedByUid,
      if (invitedByDisplayName.trim().isNotEmpty)
        'displayName': invitedByDisplayName.trim(),
    };

    for (final email in emails) {
      final ref = col.doc();
      batch.set(ref, {
        'email': email,
        'status': 'pending',
        'inviteToken': StakeholderInviteToken.generate(),
        'workspaceName': workspaceName,
        'invitedBy': invitedBy,
        'invitedAt': now,
        'lastNotifiedAt': now,
      });
    }

    await batch.commit();
  }

  @override
  Future<void> reinviteStakeholder({
    required String workspaceId,
    required String stakeholderId,
  }) async {
    final now = Timestamp.now();
    await _col(workspaceId).doc(stakeholderId).update({
      'status': 'pending',
      'inviteToken': StakeholderInviteToken.generate(),
      'respondedAt': FieldValue.delete(),
      'invitedAt': now,
      'lastNotifiedAt': now,
    });
  }

  @override
  Future<void> resendStakeholderInvite({
    required String workspaceId,
    required String stakeholderId,
  }) async {
    await _col(
      workspaceId,
    ).doc(stakeholderId).update({'lastNotifiedAt': Timestamp.now()});
  }

  @override
  Future<void> revokeStakeholderInvite({
    required String workspaceId,
    required String stakeholderId,
  }) async {
    await _col(workspaceId).doc(stakeholderId).delete();
  }
}

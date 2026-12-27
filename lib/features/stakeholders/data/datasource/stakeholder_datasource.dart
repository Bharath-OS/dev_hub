import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/core/utils/with_write_timeout.dart';
import 'package:dev_hub/features/stakeholders/data/model/stakeholder_model.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_invite_token.dart';

/// Stable Firestore document id derived from a normalized email so invite
/// creates are idempotent across client retries after a write timeout.
String stakeholderDocIdForEmail(String email) {
  final normalized = email.trim().toLowerCase();
  final encoded = Uri.encodeComponent(normalized).replaceAll('%', '_');
  return 'e_$encoded';
}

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
    final col = _col(workspaceId);
    final now = Timestamp.now();
    final invitedBy = <String, dynamic>{
      'firebaseUid': invitedByUid,
      if (invitedByDisplayName.trim().isNotEmpty)
        'displayName': invitedByDisplayName.trim(),
    };

    // Idempotent doc ids from normalized email so a timed-out client retry
    // cannot create duplicate invite documents.
    final prepared =
        <({DocumentReference<Map<String, dynamic>> ref, String email})>[
          for (final email in emails)
            (
              ref: col.doc(stakeholderDocIdForEmail(email)),
              email: email.trim().toLowerCase(),
            ),
        ];

    await withWriteTimeout(() async {
      final batch = _firestore.batch();
      for (final entry in prepared) {
        batch.set(entry.ref, {
          'email': entry.email,
          'status': 'pending',
          'inviteToken': StakeholderInviteToken.generate(),
          'workspaceName': workspaceName,
          'invitedBy': invitedBy,
          'invitedAt': now,
          'lastNotifiedAt': now,
        }, SetOptions(merge: true));
      }
      await batch.commit();
    });
  }

  @override
  Future<void> reinviteStakeholder({
    required String workspaceId,
    required String stakeholderId,
  }) async {
    final now = Timestamp.now();
    await withWriteTimeout(() async {
      await _col(workspaceId).doc(stakeholderId).update({
        'status': 'pending',
        'inviteToken': StakeholderInviteToken.generate(),
        'respondedAt': FieldValue.delete(),
        'invitedAt': now,
        'lastNotifiedAt': now,
      });
    });
  }

  @override
  Future<void> resendStakeholderInvite({
    required String workspaceId,
    required String stakeholderId,
  }) async {
    await withWriteTimeout(() async {
      await _col(
        workspaceId,
      ).doc(stakeholderId).update({'lastNotifiedAt': Timestamp.now()});
    });
  }

  @override
  Future<void> revokeStakeholderInvite({
    required String workspaceId,
    required String stakeholderId,
  }) async {
    await withWriteTimeout(() async {
      await _col(workspaceId).doc(stakeholderId).delete();
    });
  }
}

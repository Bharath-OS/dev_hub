import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/core/utils/firestore_time.dart';
import 'package:dev_hub/core/utils/with_write_timeout.dart';
import 'package:dev_hub/features/stakeholders/data/model/stakeholder_model.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_invite_token.dart';
import 'package:flutter/foundation.dart';

/// Deletes the invite, then best-effort clears the delivery receipt.
///
/// Delivery delete must not share a batch with the invite delete: until new
/// rules are deployed, a batched delivery delete fails the whole revoke.
Future<void> revokeStakeholderInviteSteps({
  required Future<void> Function() deleteInvite,
  required Future<void> Function() deleteDeliveryRecord,
  void Function(Object error, StackTrace stackTrace)? onDeliveryDeleteFailed,
}) async {
  await deleteInvite();
  try {
    await deleteDeliveryRecord();
  } catch (e, st) {
    final log = onDeliveryDeleteFailed ??
        (Object error, StackTrace stackTrace) {
          debugPrint(
            'Best-effort invite delivery delete failed after revoke: $error\n'
            '$stackTrace',
          );
        };
    log(e, st);
  }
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

  CollectionReference<Map<String, dynamic>> _deliveryCol(String workspaceId) {
    return _firestore
        .collection('Workspaces')
        .doc(workspaceId)
        .collection('StakeholderInviteDeliveries');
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

  /// Finds an existing invite for [normalizedEmail] (case-insensitive match
  /// already applied by caller). Prefer pending, else any remaining doc.
  Future<QueryDocumentSnapshot<Map<String, dynamic>>?> _existingInviteForEmail({
    required CollectionReference<Map<String, dynamic>> col,
    required String normalizedEmail,
  }) async {
    final snap = await col
        .where('email', isEqualTo: normalizedEmail)
        .limit(5)
        .get();
    if (snap.docs.isEmpty) return null;
    QueryDocumentSnapshot<Map<String, dynamic>>? pending;
    for (final doc in snap.docs) {
      final status = (doc.data()['status'] ?? '').toString();
      if (status == 'pending') {
        pending = doc;
        break;
      }
    }
    return pending ?? snap.docs.first;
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
    final now = firestoreServerTime();
    final invitedBy = <String, dynamic>{
      'firebaseUid': invitedByUid,
      if (invitedByDisplayName.trim().isNotEmpty)
        'displayName': invitedByDisplayName.trim(),
    };

    // Resolve targets *before* the write timeout so a retry after timeout
    // reuses the same pending doc / token instead of minting duplicates.
    // Doc ids stay auto-generated (portal invite-link contract).
    final writes =
        <({DocumentReference<Map<String, dynamic>> ref, Map<String, dynamic> data})>[];

    for (final raw in emails) {
      final email = raw.trim().toLowerCase();
      if (email.isEmpty) continue;

      final existing = await _existingInviteForEmail(
        col: col,
        normalizedEmail: email,
      );

      if (existing != null) {
        final status = (existing.data()['status'] ?? '').toString();
        if (status == 'pending') {
          // Timeout/retry-safe: bump notify time only — keep id + token.
          writes.add((
            ref: existing.reference,
            data: {
              'lastNotifiedAt': now,
              'workspaceName': workspaceName,
              'invitedBy': invitedBy,
            },
          ));
          continue;
        }
        if (status == 'accepted') {
          // Already a stakeholder — do not create a second invite.
          continue;
        }
        // rejected (or other): reopen as pending with a fresh token.
        writes.add((
          ref: existing.reference,
          data: {
            'email': email,
            'status': 'pending',
            'inviteToken': StakeholderInviteToken.generate(),
            'workspaceName': workspaceName,
            'invitedBy': invitedBy,
            'invitedAt': now,
            'lastNotifiedAt': now,
            'respondedAt': FieldValue.delete(),
          },
        ));
        continue;
      }

      writes.add((
        ref: col.doc(),
        data: {
          'email': email,
          'status': 'pending',
          'inviteToken': StakeholderInviteToken.generate(),
          'workspaceName': workspaceName,
          'invitedBy': invitedBy,
          'invitedAt': now,
          'lastNotifiedAt': now,
        },
      ));
    }

    if (writes.isEmpty) return;

    await withWriteTimeout(() async {
      final batch = _firestore.batch();
      for (final write in writes) {
        batch.set(write.ref, write.data, SetOptions(merge: true));
      }
      await batch.commit();
    });
  }

  @override
  Future<void> reinviteStakeholder({
    required String workspaceId,
    required String stakeholderId,
  }) async {
    final now = firestoreServerTime();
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
      ).doc(stakeholderId).update({'lastNotifiedAt': firestoreServerTime()});
    });
  }

  @override
  Future<void> revokeStakeholderInvite({
    required String workspaceId,
    required String stakeholderId,
  }) async {
    await revokeStakeholderInviteSteps(
      deleteInvite: () => withWriteTimeout(
        () => _col(workspaceId).doc(stakeholderId).delete(),
      ),
      deleteDeliveryRecord: () => withWriteTimeout(
        // Clear delivery receipt so a later re-invite does not show stale status.
        () => _deliveryCol(workspaceId).doc(stakeholderId).delete(),
      ),
    );
  }
}

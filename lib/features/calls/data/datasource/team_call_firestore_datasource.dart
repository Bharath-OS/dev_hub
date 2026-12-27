import 'package:async/async.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/core/utils/with_write_timeout.dart';
import 'package:dev_hub/features/calls/data/models/team_call_model.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';

abstract interface class TeamCallFirestoreDatasource {
  Future<String> createCall(TeamCallModel call);

  Future<void> updateCall({
    required String workspaceId,
    required String teamId,
    required String callId,
    required Map<String, dynamic> fields,
  });

  Stream<TeamCallModel?> watchCall({
    required String workspaceId,
    required String teamId,
    required String callId,
  });

  Stream<List<TeamCallModel>> watchIncomingRinging({
    required String workspaceId,
    required String teamId,
    required String calleeUid,
  });

  Stream<List<TeamCallModel>> watchCallHistory({
    required String workspaceId,
    required String teamId,
    required String participantUid,
    int limit,
  });
}

class TeamCallFirestoreDatasourceImpl implements TeamCallFirestoreDatasource {
  final FirebaseFirestore _firestore;

  TeamCallFirestoreDatasourceImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _col(
    String workspaceId,
    String teamId,
  ) {
    return _firestore
        .collection('Workspaces')
        .doc(workspaceId)
        .collection('Teams')
        .doc(teamId)
        .collection('Calls');
  }

  @override
  Future<String> createCall(TeamCallModel call) async {
    final ref = call.id.isEmpty
        ? _col(call.workspaceId, call.teamId).doc()
        : _col(call.workspaceId, call.teamId).doc(call.id);
    await withWriteTimeout(() => ref.set(call.toFirestore()));
    return ref.id;
  }

  @override
  Future<void> updateCall({
    required String workspaceId,
    required String teamId,
    required String callId,
    required Map<String, dynamic> fields,
  }) async {
    await withWriteTimeout(
      () => _col(workspaceId, teamId).doc(callId).update(fields),
    );
  }

  @override
  Stream<TeamCallModel?> watchCall({
    required String workspaceId,
    required String teamId,
    required String callId,
  }) {
    return _col(workspaceId, teamId).doc(callId).snapshots().map((snap) {
      if (!snap.exists || snap.data() == null) return null;
      return TeamCallModel.fromFirestore(snap.id, snap.data()!);
    });
  }

  @override
  Stream<List<TeamCallModel>> watchIncomingRinging({
    required String workspaceId,
    required String teamId,
    required String calleeUid,
  }) {
    final col = _col(workspaceId, teamId);
    final byInvitee = col
        .where('inviteeUids', arrayContains: calleeUid)
        .where('status', isEqualTo: TeamCallStatus.ringing.firestoreValue)
        .orderBy('createdAt', descending: true)
        .limit(5)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => TeamCallModel.fromFirestore(d.id, d.data()))
              .toList(),
        );

    final byLegacyCallee = col
        .where('calleeUid', isEqualTo: calleeUid)
        .where('status', isEqualTo: TeamCallStatus.ringing.firestoreValue)
        .orderBy('createdAt', descending: true)
        .limit(5)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => TeamCallModel.fromFirestore(d.id, d.data()))
              .toList(),
        );

    return StreamZip([byInvitee, byLegacyCallee]).map((lists) {
      final merged = <String, TeamCallModel>{};
      for (final list in lists) {
        for (final call in list) {
          merged[call.id] = call;
        }
      }
      final out = merged.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return out.take(3).toList();
    });
  }

  @override
  Stream<List<TeamCallModel>> watchCallHistory({
    required String workspaceId,
    required String teamId,
    required String participantUid,
    int limit = 30,
  }) {
    return _col(workspaceId, teamId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => TeamCallModel.fromFirestore(d.id, d.data()))
              .where(
                (c) =>
                    c.callerUid == participantUid ||
                    c.calleeUid == participantUid ||
                    c.inviteeUids.contains(participantUid),
              )
              .toList(),
        );
  }
}
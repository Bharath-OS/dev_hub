import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/core/utils/with_write_timeout.dart';
import 'package:dev_hub/features/calls/data/models/team_call_model.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/combine_latest_lists.dart';
import 'package:flutter/foundation.dart';

abstract interface class TeamCallFirestoreDatasource {
  Future<String> createCall(TeamCallModel call);

  Future<void> updateCall({
    required String workspaceId,
    required String teamId,
    required String callId,
    required Map<String, dynamic> fields,
  });

  /// Updates only when the call is still non-terminal. Returns whether written.
  Future<bool> updateCallIfActive({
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

  /// App-wide incoming ringing calls for [calleeUid] (collection group).
  Stream<List<TeamCallModel>> watchIncomingRingingForUser(String calleeUid);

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

  DocumentReference<Map<String, dynamic>> _doc(
    String workspaceId,
    String teamId,
    String callId,
  ) => _col(workspaceId, teamId).doc(callId);

  void _logListenError(Object error, StackTrace stackTrace) {
    debugPrint('Calls listen failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }

  /// Log then rethrow so StreamProviders / UI can surface retry UI.
  Never _forwardListenError(Object error, StackTrace stackTrace) {
    _logListenError(error, stackTrace);
    Error.throwWithStackTrace(error, stackTrace);
  }

  Stream<T> _withForwardedErrors<T>(Stream<T> stream) {
    return stream.handleError(_forwardListenError);
  }

  /// Errors are logged once by [_combineRinging].
  Stream<List<TeamCallModel>> _mapQuery(Query<Map<String, dynamic>> query) {
    return query.snapshots().map(
      (snap) => snap.docs
          .map((d) => TeamCallModel.fromFirestore(d.id, d.data()))
          .toList(),
    );
  }

  /// Merges invitee + legacy-callee ringing streams (combine-latest).
  ///
  /// Emits when **either** query updates so group invitees (inviteeUids only,
  /// no calleeUid) still see the incoming UI. Errors must propagate.
  @visibleForTesting
  static Stream<List<TeamCallModel>> mergeRingingStreams(
    List<Stream<List<TeamCallModel>>> streams, {
    void Function(Object error, StackTrace stackTrace)? onError,
  }) {
    return combineLatestLists<TeamCallModel>(
      streams,
      merge: TeamCallFirestoreDatasourceImpl._mergeRingingStatic,
      onError: onError,
    );
  }

  static List<TeamCallModel> _mergeRingingStatic(
    List<List<TeamCallModel>> lists,
  ) {
    final merged = <String, TeamCallModel>{};
    for (final list in lists) {
      for (final call in list) {
        merged[call.id] = call;
      }
    }
    final out = merged.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return out.take(3).toList();
  }

  Stream<List<TeamCallModel>> _combineRinging(
    Stream<List<TeamCallModel>> a,
    Stream<List<TeamCallModel>> b,
  ) {
    return mergeRingingStreams([
      a,
      b,
    ], onError: _logListenError);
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
      () => _doc(workspaceId, teamId, callId).update(fields),
    );
  }

  @override
  Future<bool> updateCallIfActive({
    required String workspaceId,
    required String teamId,
    required String callId,
    required Map<String, dynamic> fields,
  }) async {
    final ref = _doc(workspaceId, teamId, callId);
    return withWriteTimeout(() async {
      return _firestore.runTransaction((txn) async {
        final snap = await txn.get(ref);
        if (!snap.exists) return false;
        final status = TeamCallStatusX.fromFirestore(
          (snap.data()?['status'] as String?),
        );
        if (status.isTerminal) return false;
        // Missed timeout may only transition ringing → missed (never overwrite
        // accepted / in-progress).
        final nextStatus = fields['status'];
        if (nextStatus == TeamCallStatus.missed.firestoreValue &&
            status != TeamCallStatus.ringing) {
          return false;
        }
        txn.update(ref, fields);
        return true;
      });
    });
  }

  @override
  Stream<TeamCallModel?> watchCall({
    required String workspaceId,
    required String teamId,
    required String callId,
  }) {
    return _withForwardedErrors(
      _doc(workspaceId, teamId, callId).snapshots().map((snap) {
        if (!snap.exists || snap.data() == null) return null;
        return TeamCallModel.fromFirestore(snap.id, snap.data()!);
      }),
    );
  }

  @override
  Stream<List<TeamCallModel>> watchIncomingRinging({
    required String workspaceId,
    required String teamId,
    required String calleeUid,
  }) {
    final col = _col(workspaceId, teamId);
    final byInvitee = _mapQuery(
      col
          .where('inviteeUids', arrayContains: calleeUid)
          .where('status', isEqualTo: TeamCallStatus.ringing.firestoreValue)
          .orderBy('createdAt', descending: true)
          .limit(5),
    );

    final byLegacyCallee = _mapQuery(
      col
          .where('calleeUid', isEqualTo: calleeUid)
          .where('status', isEqualTo: TeamCallStatus.ringing.firestoreValue)
          .orderBy('createdAt', descending: true)
          .limit(5),
    );

    return _combineRinging(byInvitee, byLegacyCallee);
  }

  @override
  Stream<List<TeamCallModel>> watchIncomingRingingForUser(String calleeUid) {
    final group = _firestore.collectionGroup('Calls');
    final byInvitee = _mapQuery(
      group
          .where('inviteeUids', arrayContains: calleeUid)
          .where('status', isEqualTo: TeamCallStatus.ringing.firestoreValue)
          .orderBy('createdAt', descending: true)
          .limit(5),
    );
    final byLegacyCallee = _mapQuery(
      group
          .where('calleeUid', isEqualTo: calleeUid)
          .where('status', isEqualTo: TeamCallStatus.ringing.firestoreValue)
          .orderBy('createdAt', descending: true)
          .limit(5),
    );

    return _combineRinging(byInvitee, byLegacyCallee);
  }

  @override
  Stream<List<TeamCallModel>> watchCallHistory({
    required String workspaceId,
    required String teamId,
    required String participantUid,
    int limit = 30,
  }) {
    return _withForwardedErrors(
      _col(workspaceId, teamId)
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
          ),
    );
  }
}

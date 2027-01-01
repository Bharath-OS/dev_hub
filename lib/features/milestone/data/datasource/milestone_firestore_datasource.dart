import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/core/params/firestore_params.dart';
import 'package:dev_hub/core/utils/firestore_time.dart';
import 'package:dev_hub/core/utils/with_write_timeout.dart';
import 'package:dev_hub/features/milestone/data/models/milestone_model.dart';
import 'package:dev_hub/shared/data/datasources/remote/firestore_service.dart';

/// Firestore persistence under `Workspaces/{workspaceId}/Milestones`.
abstract interface class MilestoneFirestoreDatasource {
  Future<MilestoneModel> createMilestone({
    required String workspaceId,
    required MilestoneModel milestone,
  });

  Future<MilestoneModel> updateMilestone({
    required String workspaceId,
    required String milestoneId,
    required Map<String, dynamic> data,
  });

  Future<void> deleteMilestone({
    required String workspaceId,
    required String milestoneId,
  });

  Future<MilestoneModel> getMilestone({
    required String workspaceId,
    required String milestoneId,
  });

  Future<List<MilestoneModel>> getMilestones({
    required String workspaceId,
  });

  /// Live milestones for a workspace (survives navigation; not one-shot).
  Stream<List<MilestoneModel>> watchMilestones({
    required String workspaceId,
  });

  Future<MilestoneModel> adjustCounts({
    required String workspaceId,
    required String milestoneId,
    required int openDelta,
    required int closedDelta,
  });

  /// Allocates a new document id under the milestones collection.
  String generateId(String workspaceId);
}

class MilestoneFirestoreDatasourceImpl implements MilestoneFirestoreDatasource {
  final FirestoreService _databaseService;
  final FirebaseFirestore _firestore;

  MilestoneFirestoreDatasourceImpl(
    this._databaseService, {
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  String _collectionPath(String workspaceId) =>
      'Workspaces/$workspaceId/Milestones';

  @override
  String generateId(String workspaceId) {
    return _firestore.collection(_collectionPath(workspaceId)).doc().id;
  }

  @override
  Future<MilestoneModel> createMilestone({
    required String workspaceId,
    required MilestoneModel milestone,
  }) async {
    try {
      await withWriteTimeout(
        () => _databaseService.create(
          FirestoreParams(
            collectionPath: _collectionPath(workspaceId),
            id: milestone.id,
            data: milestone.toFirestore(),
          ),
        ),
      );
      return milestone;
    } catch (error) {
      throw Exception(error.toString());
    }
  }

  @override
  Future<MilestoneModel> updateMilestone({
    required String workspaceId,
    required String milestoneId,
    required Map<String, dynamic> data,
  }) async {
    try {
      final payload = {
        ...data,
        'updatedAt': firestoreServerTime(),
      };
      await withWriteTimeout(
        () => _databaseService.update(
          FirestoreParams(
            collectionPath: _collectionPath(workspaceId),
            id: milestoneId,
            data: payload,
          ),
        ),
      );
      return await getMilestone(
        workspaceId: workspaceId,
        milestoneId: milestoneId,
      );
    } catch (error) {
      throw Exception(error.toString());
    }
  }

  @override
  Future<void> deleteMilestone({
    required String workspaceId,
    required String milestoneId,
  }) async {
    try {
      await withWriteTimeout(
        () => _databaseService.delete(
          FirestoreParams(
            collectionPath: _collectionPath(workspaceId),
            id: milestoneId,
          ),
        ),
      );
    } catch (error) {
      throw Exception(error.toString());
    }
  }

  @override
  Future<MilestoneModel> getMilestone({
    required String workspaceId,
    required String milestoneId,
  }) async {
    try {
      final snapshot = await _databaseService.read(
        FirestoreParams(
          collectionPath: _collectionPath(workspaceId),
          id: milestoneId,
        ),
      );
      if (!snapshot.exists || snapshot.data() == null) {
        throw Exception('Milestone $milestoneId not found');
      }
      return MilestoneModel.fromFirestore(
        snapshot.data()!,
        documentId: milestoneId,
      );
    } catch (error) {
      throw Exception(error.toString());
    }
  }

  @override
  Future<List<MilestoneModel>> getMilestones({
    required String workspaceId,
  }) async {
    try {
      // Prefer a one-shot get over stream.first — the first snapshots()
      // emission can be an empty cache hit and look like "no milestones".
      final snapshot =
          await _firestore.collection(_collectionPath(workspaceId)).get();
      return snapshot.docs
          .map(
            (doc) => MilestoneModel.fromFirestore(
              doc.data(),
              documentId: doc.id,
            ),
          )
          .toList();
    } catch (error) {
      throw Exception(error.toString());
    }
  }

  @override
  Stream<List<MilestoneModel>> watchMilestones({
    required String workspaceId,
  }) {
    return _firestore
        .collection(_collectionPath(workspaceId))
        .snapshots()
        .map(
          (snapshot) {
            final list = snapshot.docs
                .map(
                  (doc) => MilestoneModel.fromFirestore(
                    doc.data(),
                    documentId: doc.id,
                  ),
                )
                .toList();
            list.sort((a, b) {
              final aDue = a.dueDate ?? DateTime.fromMillisecondsSinceEpoch(0);
              final bDue = b.dueDate ?? DateTime.fromMillisecondsSinceEpoch(0);
              return aDue.compareTo(bDue);
            });
            return list;
          },
        );
  }

  @override
  Future<MilestoneModel> adjustCounts({
    required String workspaceId,
    required String milestoneId,
    required int openDelta,
    required int closedDelta,
  }) async {
    try {
      if (openDelta == 0 && closedDelta == 0) {
        return await getMilestone(
          workspaceId: workspaceId,
          milestoneId: milestoneId,
        );
      }

      // Avoid Firestore runTransaction — its platform EventChannel cancel
      // path throws MissingPluginException on some FlutterFire builds when the
      // transaction stream is torn down. A get + update is enough here because
      // count deltas are small, sequential, and clamped client-side.
      final ref = _firestore
          .collection(_collectionPath(workspaceId))
          .doc(milestoneId);
      final snap = await ref.get();
      if (!snap.exists || snap.data() == null) {
        throw Exception('Milestone $milestoneId not found');
      }
      final data = snap.data()!;
      final open = (data['openIssueCount'] as num?)?.toInt() ?? 0;
      final closed = (data['closedIssueCount'] as num?)?.toInt() ?? 0;
      final nextOpen = (open + openDelta).clamp(0, 1 << 30);
      final nextClosed = (closed + closedDelta).clamp(0, 1 << 30);
      await withWriteTimeout(
        () => ref.update({
          'openIssueCount': nextOpen,
          'closedIssueCount': nextClosed,
          'updatedAt': firestoreServerTime(),
        }),
      );

      return await getMilestone(
        workspaceId: workspaceId,
        milestoneId: milestoneId,
      );
    } catch (error) {
      throw Exception(error.toString());
    }
  }
}

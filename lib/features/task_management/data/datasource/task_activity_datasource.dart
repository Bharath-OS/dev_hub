import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/core/utils/firestore_time.dart';
import 'package:dev_hub/features/task_management/data/models/task_activity_model.dart';

abstract interface class TaskActivityDatasource {
  Future<void> addActivity({
    required String workspaceId,
    required String teamId,
    required String issueId,
    required TaskActivityModel activity,
  });

  Stream<List<TaskActivityModel>> watchActivities({
    required String workspaceId,
    required String teamId,
    required String issueId,
  });

  Future<List<TaskActivityModel>> fetchRecentActivities({
    required String workspaceId,
    required String teamId,
    required String issueId,
    int limit,
  });
}

class TaskActivityDatasourceImpl implements TaskActivityDatasource {
  final FirebaseFirestore _firestore;

  TaskActivityDatasourceImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _col({
    required String workspaceId,
    required String teamId,
    required String issueId,
  }) {
    return _firestore
        .collection('Workspaces')
        .doc(workspaceId)
        .collection('Teams')
        .doc(teamId)
        .collection('Tasks')
        .doc(issueId)
        .collection('Activities');
  }

  @override
  Future<void> addActivity({
    required String workspaceId,
    required String teamId,
    required String issueId,
    required TaskActivityModel activity,
  }) async {
    final ref = _col(
      workspaceId: workspaceId,
      teamId: teamId,
      issueId: issueId,
    );
    final doc = activity.id.isEmpty ? ref.doc() : ref.doc(activity.id);
    await doc.set(activity.toFirestore());
  }

  @override
  Stream<List<TaskActivityModel>> watchActivities({
    required String workspaceId,
    required String teamId,
    required String issueId,
  }) {
    // Older activities store ISO strings and new ones store timestamps, so
    // sort after reading instead of orderBy.
    return _col(
      workspaceId: workspaceId,
      teamId: teamId,
      issueId: issueId,
    ).snapshots().map(
          (snap) => _newestFirst(
            snap.docs
                .map((d) => TaskActivityModel.fromFirestore(d.id, d.data()))
                .toList(),
          ),
        );
  }

  @override
  Future<List<TaskActivityModel>> fetchRecentActivities({
    required String workspaceId,
    required String teamId,
    required String issueId,
    int limit = 5,
  }) async {
    final snap = await _col(
      workspaceId: workspaceId,
      teamId: teamId,
      issueId: issueId,
    ).get();

    return _newestFirst(
      snap.docs
          .map((d) => TaskActivityModel.fromFirestore(d.id, d.data()))
          .toList(),
    ).take(limit).toList();
  }
}

List<TaskActivityModel> _newestFirst(List<TaskActivityModel> activities) {
  activities.sort((a, b) {
    final aTime = readFirestoreDateTime(a.createdAt);
    final bTime = readFirestoreDateTime(b.createdAt);
    if (aTime == null && bTime == null) return b.id.compareTo(a.id);
    if (aTime == null) return -1;
    if (bTime == null) return 1;
    final byTime = bTime.compareTo(aTime);
    if (byTime != 0) return byTime;
    return b.id.compareTo(a.id);
  });
  return activities;
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/core/utils/with_write_timeout.dart';
import 'package:dev_hub/features/workspace/data/model/workspace_announcement_model.dart';

abstract interface class WorkspaceAnnouncementDatasource {
  Stream<List<WorkspaceAnnouncementModel>> watchAnnouncements({
    required String workspaceId,
  });

  Future<void> createAnnouncement({
    required String workspaceId,
    required WorkspaceAnnouncementModel announcement,
  });

  String generateId(String workspaceId);
}

class WorkspaceAnnouncementDatasourceImpl
    implements WorkspaceAnnouncementDatasource {
  final FirebaseFirestore _firestore;

  WorkspaceAnnouncementDatasourceImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _col(String workspaceId) {
    return _firestore
        .collection('Workspaces')
        .doc(workspaceId)
        .collection('Announcements');
  }

  @override
  String generateId(String workspaceId) => _col(workspaceId).doc().id;

  @override
  Stream<List<WorkspaceAnnouncementModel>> watchAnnouncements({
    required String workspaceId,
  }) {
    return _col(workspaceId)
        .orderBy('createdAt', descending: true)
        .limit(25)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map(
                (d) => WorkspaceAnnouncementModel.fromFirestore(
                  d.id,
                  d.data(),
                ),
              )
              .toList(),
        );
  }

  @override
  Future<void> createAnnouncement({
    required String workspaceId,
    required WorkspaceAnnouncementModel announcement,
  }) async {
    final ref = announcement.id.isEmpty
        ? _col(workspaceId).doc()
        : _col(workspaceId).doc(announcement.id);
    await withWriteTimeout(() => ref.set(announcement.toFirestore()));
  }
}
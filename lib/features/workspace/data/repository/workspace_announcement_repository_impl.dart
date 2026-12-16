import 'package:dev_hub/features/workspace/data/datasource/workspace_announcement_datasource.dart';
import 'package:dev_hub/features/workspace/data/model/workspace_announcement_model.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_announcement_entity.dart';
import 'package:dev_hub/features/workspace/domain/repository/workspace_announcement_repository.dart';

class WorkspaceAnnouncementRepositoryImpl
    implements WorkspaceAnnouncementRepository {
  final WorkspaceAnnouncementDatasource _datasource;

  WorkspaceAnnouncementRepositoryImpl(this._datasource);

  @override
  Stream<List<WorkspaceAnnouncementEntity>> watchAnnouncements({
    required String workspaceId,
  }) {
    return _datasource
        .watchAnnouncements(workspaceId: workspaceId)
        .map((list) => list.map((m) => m.toEntity()).toList());
  }

  @override
  Future<void> createAnnouncement({
    required String workspaceId,
    required WorkspaceAnnouncementEntity announcement,
  }) {
    final model = WorkspaceAnnouncementModel(
      id: announcement.id,
      title: announcement.title,
      body: announcement.body,
      createdAt: announcement.createdAt,
      createdByUid: announcement.createdByUid,
      createdByName: announcement.createdByName,
      pinned: announcement.pinned,
    );
    return _datasource.createAnnouncement(
      workspaceId: workspaceId,
      announcement: model,
    );
  }
}
import 'package:dev_hub/features/workspace/domain/entity/workspace_announcement_entity.dart';
import 'package:dev_hub/features/workspace/domain/repository/workspace_announcement_repository.dart';

class WatchWorkspaceAnnouncementsUseCase {
  final WorkspaceAnnouncementRepository _repository;

  WatchWorkspaceAnnouncementsUseCase(this._repository);

  Stream<List<WorkspaceAnnouncementEntity>> call(String workspaceId) {
    return _repository.watchAnnouncements(workspaceId: workspaceId);
  }
}

class CreateWorkspaceAnnouncementUseCase {
  final WorkspaceAnnouncementRepository _repository;

  CreateWorkspaceAnnouncementUseCase(this._repository);

  Future<void> call({
    required String workspaceId,
    required WorkspaceAnnouncementEntity announcement,
  }) {
    return _repository.createAnnouncement(
      workspaceId: workspaceId,
      announcement: announcement,
    );
  }
}
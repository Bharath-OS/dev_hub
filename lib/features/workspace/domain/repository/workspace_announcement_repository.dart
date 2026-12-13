import 'package:dev_hub/features/workspace/domain/entity/workspace_announcement_entity.dart';

abstract interface class WorkspaceAnnouncementRepository {
  Stream<List<WorkspaceAnnouncementEntity>> watchAnnouncements({
    required String workspaceId,
  });

  Future<void> createAnnouncement({
    required String workspaceId,
    required WorkspaceAnnouncementEntity announcement,
  });
}
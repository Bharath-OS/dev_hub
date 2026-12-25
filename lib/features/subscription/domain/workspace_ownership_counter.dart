import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';

int countOwnedAdminWorkspaces({
  required List<WorkspaceEntity> workspaces,
  required String githubId,
}) {
  final id = githubId.trim();
  if (id.isEmpty) return 0;
  return workspaces
      .where(
        (w) =>
            w.adminId.trim() == id ||
            w.adminUids.any((uid) => uid.trim() == id),
      )
      .length;
}

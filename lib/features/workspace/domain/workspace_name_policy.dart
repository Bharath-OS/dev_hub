import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';

/// Workspace naming rules for create/edit flows.
abstract final class WorkspaceNamePolicy {
  static String normalize(String name) => name.trim().toLowerCase();

  static bool isBlank(String name) => normalize(name).isEmpty;

  static bool isDuplicateName({
    required String name,
    required Iterable<WorkspaceEntity> existing,
    String? excludingWorkspaceId,
  }) {
    final normalized = normalize(name);
    if (normalized.isEmpty) return false;
    for (final workspace in existing) {
      if (excludingWorkspaceId != null && workspace.id == excludingWorkspaceId) {
        continue;
      }
      if (normalize(workspace.name) == normalized) return true;
    }
    return false;
  }
}
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';

/// Keeps workspaces that belong to the signed-in current organization.
///
/// Matches [WorkspaceEntity.orgId] to [currentOrganizationId]. When the
/// workspace organization id is missing, falls back to [githubOrgLogin].
List<WorkspaceEntity> workspacesForCurrentOrganization({
  required List<WorkspaceEntity> workspaces,
  required String? currentOrganizationId,
  required String? currentOrganizationLogin,
}) {
  final currentId = currentOrganizationId?.trim() ?? '';
  final currentLogin = currentOrganizationLogin?.trim().toLowerCase() ?? '';
  if (currentId.isEmpty && currentLogin.isEmpty) {
    return List<WorkspaceEntity>.from(workspaces);
  }

  return workspaces.where((workspace) {
    final orgId = workspace.orgId.trim();
    if (currentId.isNotEmpty && orgId.isNotEmpty) {
      return orgId == currentId;
    }
    if (currentLogin.isEmpty) return false;
    return workspace.githubOrgLogin.trim().toLowerCase() == currentLogin;
  }).toList();
}

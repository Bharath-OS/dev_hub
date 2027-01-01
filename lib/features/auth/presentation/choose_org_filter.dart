import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';

enum OrgFilter { all, admin, member }

bool isOrgAdminRole(GitHubOrgInfo org) {
  final role = org.role?.toLowerCase() ?? '';
  return role == 'admin' || role == 'owner';
}

List<GitHubOrgInfo> filterOrganizations(
  List<GitHubOrgInfo> organizations,
  OrgFilter filter,
) {
  switch (filter) {
    case OrgFilter.admin:
      return organizations.where(isOrgAdminRole).toList();
    case OrgFilter.member:
      return organizations.where((org) => !isOrgAdminRole(org)).toList();
    case OrgFilter.all:
      return organizations;
  }
}

GitHubOrgInfo? reconcileOrgSelection({
  required GitHubOrgInfo? selected,
  required List<GitHubOrgInfo> visible,
}) {
  if (selected != null && visible.any((org) => org.id == selected.id)) {
    return selected;
  }
  return visible.isNotEmpty ? visible.first : null;
}

/// Continue is available only when the account has more than one organization
/// and the selection is a different organization from the current one.
/// A first login with no current organization can continue after a selection.
bool canContinueOrganizationSelection({
  required List<GitHubOrgInfo> organizations,
  required GitHubOrgInfo? selected,
  required String? currentOrganizationId,
  required String? currentOrganizationLogin,
}) {
  if (organizations.length <= 1 || selected == null) return false;
  final currentId = currentOrganizationId?.trim() ?? '';
  final currentLogin = currentOrganizationLogin?.trim() ?? '';
  if (currentId.isEmpty && currentLogin.isEmpty) return true;
  if (currentId.isNotEmpty && selected.id == currentId) return false;
  if (currentLogin.isNotEmpty &&
      selected.login.toLowerCase() == currentLogin.toLowerCase()) {
    return false;
  }
  return true;
}

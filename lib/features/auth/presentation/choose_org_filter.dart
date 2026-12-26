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

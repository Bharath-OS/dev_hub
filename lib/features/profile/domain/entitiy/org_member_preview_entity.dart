class OrgMemberPreviewEntity {
  final String displayName;
  final String githubUsername;
  final String roleLabel;
  final String? avatarUrl;

  const OrgMemberPreviewEntity({
    required this.displayName,
    required this.githubUsername,
    required this.roleLabel,
    this.avatarUrl,
  });
}

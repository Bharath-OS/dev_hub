abstract class MemberEntity {
  final String uid;
  final String workspaceId;
  final String memberName;
  final String githubUsername;
  final String memberAvatarUrl;
  final String memberEmail;

  /// Legacy single-role field. Prefer [teamRoles] for team-scoped display.
  final String role;
  final String? invitedBy; //uid of the admin
  final DateTime joinedAt;

  /// Team document ids this member belongs to under the workspace.
  final List<String> teamIds;

  /// Per-team role labels keyed by team id (e.g. Developer / Team Lead).
  final Map<String, String> teamRoles;

  MemberEntity({
    required this.uid,
    required this.memberName,
    required this.memberEmail,
    required this.memberAvatarUrl,
    required this.role,
    required this.joinedAt,
    required this.githubUsername,
    this.invitedBy,
    required this.workspaceId,
    List<String>? teamIds,
    Map<String, String>? teamRoles,
  })  : teamIds = List.unmodifiable(teamIds ?? const []),
        teamRoles = Map.unmodifiable(teamRoles ?? const {});

  /// Role shown for [teamId], falling back to legacy [role].
  String roleForTeam(String teamId) {
    final mapped = teamRoles[teamId];
    if (mapped != null && mapped.isNotEmpty) return mapped;
    return role;
  }
}

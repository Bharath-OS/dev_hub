
enum RepoRoles {
  workspaceAdmin('admin', 'Workspace Admin'),
  developer('pull', 'Developer'),
  teamLead('maintain', 'Team Lead');

  /// GitHub collaborator permission value (pull, triage, push, maintain, admin).
  final String apiValue;

  /// User-friendly role name shown in the UI.
  final String label;

  const RepoRoles(this.apiValue, this.label);

  bool get isWorkspaceAdmin => this == RepoRoles.workspaceAdmin;

  bool get isDeveloper => this == RepoRoles.developer;

  bool get isTeamLead => this == RepoRoles.teamLead;

  /// GitHub team membership role (`member` | `maintainer`).
  /// Team Leads become maintainers; everyone else is a regular team member.
  /// Repo access still comes from the team's base `permission` on linked repos.
  String get githubTeamMembershipRole =>
      isTeamLead ? 'maintainer' : 'member';
}

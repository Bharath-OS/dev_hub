class ApiEndpoints {
  String searchUserEndpoint({required String userName}) =>
      "/search/users?q=$userName";
  String inviteMemberToWorkspaceEndpoint({required String orgName}) =>
      "/orgs/$orgName/invitations";

  String getOrganizationRepositoriesEndpoint({required String orgName}) =>
      "/orgs/$orgName/repos";

  String getOrgMembersEndpoint({required String orgName}) =>
      "/orgs/$orgName/members";

  String checkOrgMembershipStatusEndpoint({
    required String orgName,
    required String username,
  }) => "/orgs/$orgName/members/$username";

  String sendOrgInvitationEndpoint({required String orgName}) =>
      '/orgs/$orgName/invitations';

  /// List the organization's pending invitations (`GET`, admin only).
  String listOrgInvitationsEndpoint({required String orgName}) =>
      '/orgs/$orgName/invitations';

  /// Cancel a pending organization invitation (`DELETE`, admin only).
  String cancelOrgInvitationEndpoint({
    required String orgName,
    required int invitationId,
  }) => '/orgs/$orgName/invitations/$invitationId';

  /// Remove a user from the organization (`DELETE`, admin only).
  String removeOrgMemberEndpoint({
    required String orgName,
    required String username,
  }) => '/orgs/$orgName/members/$username';

  String giveRepositoryAccessEndpoint({
    required String ownerName,
    required String username,
    required String repoName,
  }) {
    // repositoryName may be a GitHub full name like "owner/repo";
    // the endpoint needs the bare repo name with the owner supplied separately.
    final bareRepoName = repoName.split('/').last;
    return '/repos/$ownerName/$bareRepoName/collaborators/$username';
  }

  String getRepoCollaboratorsEndpoint({
    required String ownerNameWithRepoName,
  }) => '/repos/$ownerNameWithRepoName/collaborators?per_page=100';

  String getAuthenticatedUserEndpoint() => '/user';

  String invokeRepoAccessEndpoint({
    required String ownerNameWithRepoName,
    required String username,
  }) => '/repos/$ownerNameWithRepoName/collaborators/$username';

  String createTeamEndpoint({required String orgName}) =>
      '/orgs/$orgName/teams';

  String updateTeamEndpoint({
    required String orgName,
    required String teamSlug,
  }) => '/orgs/$orgName/teams/$teamSlug';

  String deleteATeamEndpoint({
    required String orgName,
    required String teamSlug,
  }) => '/orgs/$orgName/teams/$teamSlug';

  String getAllTeamsInOrgEndpoint({required String orgName}) =>
      '/orgs/$orgName/teams';

  String getASpecificTeamEndpoint({
    required String orgName,
    required String teamSlug,
  }) => '/orgs/$orgName/teams/$teamSlug';

  /// Add or update a user's membership on a GitHub team
  /// (`PUT /orgs/{org}/teams/{team_slug}/memberships/{username}`).
  /// Body role must be `member` or `maintainer`.
  String addOrUpdateTeamMembershipEndpoint({
    required String orgName,
    required String teamSlug,
    required String username,
  }) => '/orgs/$orgName/teams/$teamSlug/memberships/$username';

  /// Read a user's membership on a GitHub team
  /// (`GET /orgs/{org}/teams/{team_slug}/memberships/{username}`).
  String getTeamMembershipEndpoint({
    required String orgName,
    required String teamSlug,
    required String username,
  }) => '/orgs/$orgName/teams/$teamSlug/memberships/$username';

  /// Remove a user from a GitHub team
  /// (`DELETE /orgs/{org}/teams/{team_slug}/memberships/{username}`).
  String removeTeamMembershipEndpoint({
    required String orgName,
    required String teamSlug,
    required String username,
  }) => '/orgs/$orgName/teams/$teamSlug/memberships/$username';

  String checkUserRepoStatusEndpoint({
    required String orgNameWithRepoName,
    required String username,
  }) => '/repos/$orgNameWithRepoName/collaborators/$username/permission';

  String getUserProfileEndpoint({required String username}) =>
      '/users/$username';

  /// Creates an issue in a repository
  String createIssueEndpoint({
    required String owner,
    required String repo,
  }) => '/repos/$owner/$repo/issues';

  /// Gets a specific issue
  String getIssueEndpoint({
    required String owner,
    required String repo,
    required String issueNumber,
  }) => '/repos/$owner/$repo/issues/$issueNumber';

  /// Lists all issues in a repository
  String listIssuesEndpoint({
    required String owner,
    required String repo,
  }) => '/repos/$owner/$repo/issues';

  /// Updates a specific issue
  String updateIssueEndpoint({
    required String owner,
    required String repo,
    required String issueNumber,
  }) => '/repos/$owner/$repo/issues/$issueNumber';

  /// Locks an issue
  String lockIssueEndpoint({
    required String owner,
    required String repo,
    required String issueNumber,
  }) => '/repos/$owner/$repo/issues/$issueNumber/lock';

  /// Unlocks an issue (same endpoint; use DELETE method)
  String unlockIssueEndpoint({
    required String owner,
    required String repo,
    required String issueNumber,
  }) => '/repos/$owner/$repo/issues/$issueNumber/lock';

  /// Note: The GitHub REST API does not provide a direct endpoint to "delete"
  /// an issue; closing the issue (update state) is the common approach.
}

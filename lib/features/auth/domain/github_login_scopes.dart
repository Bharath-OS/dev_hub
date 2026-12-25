/// GitHub OAuth scopes requested at login.
///
/// Issue writes and pull request reads use the GitHub App installation token,
/// so login only needs profile and organization membership.
const githubLoginScopes = <String>['user', 'read:org'];

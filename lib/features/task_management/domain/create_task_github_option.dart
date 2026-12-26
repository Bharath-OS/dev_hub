/// Rules for the "Create a GitHub issue" option on the create-task sheet.
///
/// Local (workspace-only) tasks must never require a GitHub App. The checkbox
/// is only enabled when the team has a linked repo and the workspace App can
/// write issues.
class CreateTaskGitHubOption {
  CreateTaskGitHubOption._();

  /// True when the UI may offer creating a GitHub-backed issue.
  static bool canOffer({
    required bool hasLinkedRepo,
    required bool githubAppReady,
  }) {
    return hasLinkedRepo && githubAppReady;
  }

  /// Default checkbox value for a new task. Always off so create never fails
  /// with a GitHub App 400 unless the user explicitly opts in.
  static bool defaultChecked({
    required bool hasLinkedRepo,
    required bool githubAppReady,
  }) {
    return false;
  }

  /// Effective flag passed to [CreateIssueParams]: never true when unavailable.
  static bool resolveCreateGitHubIssue({
    required bool userWantsGitHubIssue,
    required bool hasLinkedRepo,
    required bool githubAppReady,
  }) {
    if (!canOffer(
      hasLinkedRepo: hasLinkedRepo,
      githubAppReady: githubAppReady,
    )) {
      return false;
    }
    return userWantsGitHubIssue;
  }

  static String subtitle({
    required bool hasLinkedRepo,
    required bool githubAppReady,
  }) {
    if (!hasLinkedRepo) {
      return 'Link a repository to this team before creating a GitHub issue.';
    }
    if (!githubAppReady) {
      return 'Connect the Dev Hub GitHub App for this workspace to create GitHub issues. You can still create a local task.';
    }
    return 'Leave this off for work that does not need a GitHub issue.';
  }
}

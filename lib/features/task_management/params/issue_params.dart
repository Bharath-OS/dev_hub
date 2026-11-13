class CreateIssueParams {
  final String title;
  final String description;
  final String workspaceId;
  final String teamId;
  final String owner;
  final String repo;
  final String state;
  final List<String> assignees;
  final String? milestone;
  final String? milestoneId;
  final String? priority;

  CreateIssueParams({
    required this.title,
    required this.description,
    required this.workspaceId,
    required this.teamId,
    required this.owner,
    required this.repo,
    this.state = 'open',
    this.assignees = const [],
    this.milestone,
    this.milestoneId,
    this.priority,
  });

  /// Body for `POST /repos/{owner}/{repo}/issues`.
  Map<String, dynamic> toGitHubBody() {
    return {
      'title': title,
      'body': description,
      if (assignees.isNotEmpty) 'assignees': assignees,
    };
  }
}

class UpdateIssueParams {
  final String issueId;
  final String owner;
  final String repo;
  final String workspaceId;
  final String teamId;
  final String? title;
  final String? description;
  final List<String>? assignees;
  final String? milestone;
  final String? milestoneId;
  final bool clearMilestone;
  final String? state;

  /// GitHub close reason: `completed`, `not_planned`, or `reopened`.
  final String? stateReason;
  final String? priority;

  UpdateIssueParams({
    required this.issueId,
    required this.owner,
    required this.repo,
    required this.workspaceId,
    required this.teamId,
    this.title,
    this.description,
    this.assignees,
    this.milestone,
    this.milestoneId,
    this.clearMilestone = false,
    this.state,
    this.stateReason,
    this.priority,
  });

  /// Body for `PATCH /repos/{owner}/{repo}/issues/{issue_number}`.
  Map<String, dynamic> toGitHubBody() {
    return {
      if (title != null) 'title': title,
      if (description != null) 'body': description,
      if (assignees != null) 'assignees': assignees,
      if (state != null) 'state': state,
      if (stateReason != null) 'state_reason': stateReason,
    };
  }
}

class DeleteIssueParams {
  final String issueId;
  final String workspaceId;
  final String teamId;
  final String owner;
  final String repo;

  DeleteIssueParams({
    required this.issueId,
    required this.workspaceId,
    required this.teamId,
    required this.owner,
    required this.repo,
  });
}

class GetIssueParams {
  final String issueId;
  final String owner;
  final String repo;
  final String workspaceId;
  final String teamId;

  GetIssueParams({
    required this.issueId,
    required this.owner,
    required this.repo,
    required this.workspaceId,
    required this.teamId,
  });
}

class GetAllIssuesParams {
  final String workspaceId;
  final String teamId;
  final String owner;
  final String repo;

  GetAllIssuesParams({
    required this.workspaceId,
    required this.teamId,
    required this.owner,
    required this.repo,
  });
}

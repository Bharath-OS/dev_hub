class CreateIssueParams {
  final String title;
  final String description;
  final String workspaceId;
  final String teamId;
  final String owner;
  final String repo;
  final String state;
  final String assignee;
  final String? milestone;
  final String? priority;

  CreateIssueParams({
    required this.title,
    required this.description,
    required this.workspaceId,
    required this.teamId,
    required this.owner,
    required this.repo,
    this.state = 'open',
    required this.assignee,
    this.milestone,
    this.priority,
  });

  /// Body for `POST /repos/{owner}/{repo}/issues`.
  Map<String, dynamic> toGitHubBody() {
    return {
      'title': title,
      'body': description,
      if (assignee.isNotEmpty) 'assignees': [assignee],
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
  final String? assignee;
  final String? milestone;
  final String? state;
  final String? priority;

  UpdateIssueParams({
    required this.issueId,
    required this.owner,
    required this.repo,
    required this.workspaceId,
    required this.teamId,
    this.title,
    this.description,
    this.assignee,
    this.milestone,
    this.state,
    this.priority,
  });

  /// Body for `PATCH /repos/{owner}/{repo}/issues/{issue_number}`.
  Map<String, dynamic> toGitHubBody() {
    return {
      if (title != null) 'title': title,
      if (description != null) 'body': description,
      if (assignee != null) 'assignees': [assignee],
      if (state != null) 'state': state,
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

import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';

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
  final String? dueDate;
  final String? actorLogin;
  final String? actorUid;
  final String? actorDisplayName;
  final String? actorAvatarUrl;

  /// When false, the task is stored in Firestore only and no GitHub issue is created.
  final bool createGitHubIssue;

  CreateIssueParams({
    required this.title,
    required this.description,
    required this.workspaceId,
    required this.teamId,
    required this.owner,
    required this.repo,
    this.state = 'created',
    this.assignees = const [],
    this.milestone,
    this.milestoneId,
    this.priority,
    this.dueDate,
    this.actorLogin,
    this.actorUid,
    this.actorDisplayName,
    this.actorAvatarUrl,
    this.createGitHubIssue = false,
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
  final String? dueDate;
  final bool clearDueDate;
  final String? actorLogin;
  final String? actorUid;
  final String? actorDisplayName;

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
    this.dueDate,
    this.clearDueDate = false,
    this.actorLogin,
    this.actorUid,
    this.actorDisplayName,
  });

  /// Body for `PATCH /repos/{owner}/{repo}/issues/{issue_number}`.
  Map<String, dynamic> toGitHubBody() {
    final githubState = state == null
        ? null
        : ((state == 'completed' || state == 'closed') ? 'closed' : 'open');
    return {
      if (title != null) 'title': title,
      if (description != null) 'body': description,
      if (assignees != null) 'assignees': assignees,
      'state': ?githubState,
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
  final String? actorLogin;
  final String? actorUid;

  DeleteIssueParams({
    required this.issueId,
    required this.workspaceId,
    required this.teamId,
    required this.owner,
    required this.repo,
    this.actorLogin,
    this.actorUid,
  });
}

class GetAssignedIssuesParams {
  final String githubUsername;

  GetAssignedIssuesParams({required this.githubUsername});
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

class TransitionTaskStatusParams {
  final TasksEntity task;
  final TaskStatus currentStatus;
  final TaskStatus targetStatus;
  final String owner;
  final String repo;
  final String workspaceId;
  final String teamId;
  final String? actorLogin;
  final String? actorUid;
  final String? actorDisplayName;

  TransitionTaskStatusParams({
    required this.task,
    required this.targetStatus,
    required this.owner,
    required this.repo,
    required this.workspaceId,
    required this.teamId,
    this.actorLogin,
    this.actorUid,
    this.actorDisplayName,
    TaskStatus? currentStatus,
  }) : currentStatus = currentStatus ?? task.status;
}

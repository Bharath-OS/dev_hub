class CreateMilestoneParams {
  final String workspaceId;
  final String title;
  final String description;
  final DateTime? dueDate;
  final String owner;
  final String repo;
  final String createdBy;

  const CreateMilestoneParams({
    required this.workspaceId,
    required this.title,
    required this.description,
    required this.owner,
    required this.repo,
    required this.createdBy,
    this.dueDate,
  });
}

class UpdateMilestoneParams {
  final String workspaceId;
  final String milestoneId;
  final String? title;
  final String? description;
  final DateTime? dueDate;
  final bool clearDueDate;
  final String? state;
  final String? actorUid;
  final String? actorLogin;
  final String? actorName;

  const UpdateMilestoneParams({
    required this.workspaceId,
    required this.milestoneId,
    this.title,
    this.description,
    this.dueDate,
    this.clearDueDate = false,
    this.state,
    this.actorUid,
    this.actorLogin,
    this.actorName,
  });
}

class DeleteMilestoneParams {
  final String workspaceId;
  final String milestoneId;

  const DeleteMilestoneParams({
    required this.workspaceId,
    required this.milestoneId,
  });
}

class GetMilestonesParams {
  final String workspaceId;

  const GetMilestonesParams({required this.workspaceId});
}

class GetMilestoneParams {
  final String workspaceId;
  final String milestoneId;

  const GetMilestoneParams({
    required this.workspaceId,
    required this.milestoneId,
  });
}

/// Delta applied to denormalized open/closed issue counters on a milestone.
class AdjustMilestoneCountsParams {
  final String workspaceId;
  final String milestoneId;
  final int openDelta;
  final int closedDelta;

  const AdjustMilestoneCountsParams({
    required this.workspaceId,
    required this.milestoneId,
    this.openDelta = 0,
    this.closedDelta = 0,
  });
}

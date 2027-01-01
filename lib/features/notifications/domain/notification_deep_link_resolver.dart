import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/milestone/domain/entity/milestone_entity.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';

/// Loads entities needed to resolve notification deep links (Firestore in prod).
abstract interface class NotificationDeepLinkResolver {
  Future<WorkspaceEntity?> loadWorkspace(String workspaceId);

  Future<TeamEntity?> loadTeam({
    required String workspaceId,
    required String teamId,
  });

  Future<TeamCallEntity?> loadCall({
    required String workspaceId,
    required String teamId,
    required String callId,
  });

  Future<TasksEntity?> loadTask({
    required String workspaceId,
    required String teamId,
    required String taskId,
  });

  Future<MilestoneEntity?> loadMilestone({
    required String workspaceId,
    required String milestoneId,
  });
}

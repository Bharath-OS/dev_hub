import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/milestone/domain/entity/milestone_entity.dart';
import 'package:dev_hub/features/notifications/domain/notification_deep_link_resolver.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';

/// In-memory [NotificationDeepLinkResolver] for integration tests (no Firebase).
class FakeNotificationDeepLinkResolver implements NotificationDeepLinkResolver {
  FakeNotificationDeepLinkResolver({
    this.stubWorkspace,
    this.stubTeam,
    this.stubTask,
    this.stubCall,
    this.stubMilestone,
  });

  final WorkspaceEntity? stubWorkspace;
  final TeamEntity? stubTeam;
  final TasksEntity? stubTask;
  final TeamCallEntity? stubCall;
  final MilestoneEntity? stubMilestone;

  @override
  Future<WorkspaceEntity?> loadWorkspace(String workspaceId) async =>
      stubWorkspace;

  @override
  Future<TeamEntity?> loadTeam({
    required String workspaceId,
    required String teamId,
  }) async => stubTeam;

  @override
  Future<TasksEntity?> loadTask({
    required String workspaceId,
    required String teamId,
    required String taskId,
  }) async => stubTask;

  @override
  Future<TeamCallEntity?> loadCall({
    required String workspaceId,
    required String teamId,
    required String callId,
  }) async => stubCall;

  @override
  Future<MilestoneEntity?> loadMilestone({
    required String workspaceId,
    required String milestoneId,
  }) async => stubMilestone;
}

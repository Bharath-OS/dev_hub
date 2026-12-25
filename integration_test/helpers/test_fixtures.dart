import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';

class IntegrationFixtures {
  static const workspaceId = 'ws-integration';
  static const teamId = 42;

  static WorkspaceEntity workspace() => WorkspaceEntity(
        id: workspaceId,
        name: 'Integration Workspace',
        orgId: 'org-1',
        githubOrgLogin: 'acme',
        repositoryName: 'dev-hub',
        adminId: 'admin-1',
        memberUids: const ['admin-1'],
        adminUids: const ['admin-1'],
        numberOfTeams: 1,
      );

  static TeamModel team() => TeamModel(
        id: teamId,
        workspaceId: workspaceId,
        orgName: 'acme',
        name: 'Platform',
        description: '',
        avatarUrl: '',
        githubTeamSlug: 'platform',
        githubRepoName: 'dev-hub',
        githubRepoFullName: 'acme/dev-hub',
        createdAt: DateTime.utc(2026, 1, 1),
        updatedAt: DateTime.utc(2026, 1, 1),
        membersIds: const ['1'],
        teamLeadIds: const ['1'],
        privacy: 'closed',
        permission: 'push',
        memberCount: 1,
        repoCount: 1,
      );

  static TasksEntity task({
    String id = 'task-1',
    TaskStatus status = TaskStatus.created,
  }) =>
      TasksEntity(
        id: id,
        title: 'Ship integration tests',
        description: '',
        assignees: const [],
        priority: TaskPriority.medium,
        workspaceId: workspaceId,
        teamId: teamId,
        createdAt: DateTime.utc(2026, 1, 1),
        status: status,
      );
}
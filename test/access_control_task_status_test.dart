import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/features/membership/data/model/member_model.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AccessControl task status', () {
    final assignee = MemberModel(
      uid: 'uid1',
      memberName: 'Alice',
      memberEmail: '',
      memberAvatarUrl: '',
      role: 'developer',
      joinedAt: DateTime(2026),
      githubUsername: 'alice',
      workspaceId: 'ws',
      invitedBy: null,
    );

    final task = TasksEntity(
      id: '1',
      title: 'T',
      description: '',
      assignees: [assignee],
      priority: TaskPriority.low,
      workspaceId: 'ws',
      teamId: 1,
      createdAt: DateTime(2026),
    );

    final team = TeamModel(
      id: 1,
      workspaceId: 'ws',
      orgName: 'org',
      name: 'Team',
      description: '',
      avatarUrl: '',
      githubTeamSlug: 'team',
      githubRepoName: 'repo',
      githubRepoFullName: 'org/repo',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      membersIds: const [],
      teamLeadIds: const [],
      privacy: 'closed',
      permission: 'pull',
      memberCount: 1,
      repoCount: 1,
    );

    test('assignee may transition status via canTransitionTaskStatus', () {
      expect(
        AccessControl.canTransitionTaskStatus(
          task: task,
          team: team,
          githubId: 'other',
          githubUsername: 'alice',
        ),
        isTrue,
      );
    });

    test('non-assignee member cannot transition status', () {
      expect(
        AccessControl.canTransitionTaskStatus(
          task: task,
          team: team,
          githubId: 'other',
          githubUsername: 'bob',
        ),
        isFalse,
      );
    });
  });
}
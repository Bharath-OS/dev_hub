import 'package:dev_hub/core/constants/repo_roles.dart';
import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:flutter_test/flutter_test.dart';

class _Member extends MemberEntity {
  _Member({
    required super.uid,
    required super.role,
    super.teamRoles,
  }) : super(
          memberName: 'M',
          memberEmail: '',
          memberAvatarUrl: '',
          githubUsername: 'user',
          joinedAt: DateTime.utc(2026),
          workspaceId: 'ws',
        );
}

TeamModel _team() => TeamModel(
      id: 1,
      workspaceId: 'ws',
      orgName: 'org',
      name: 'Team',
      description: '',
      avatarUrl: '',
      githubTeamSlug: 't',
      githubRepoName: 'r',
      githubRepoFullName: 'o/r',
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
      membersIds: const ['1'],
      teamLeadIds: const ['2'],
      privacy: '',
      permission: '',
      memberCount: 1,
      repoCount: 0,
    );

WorkspaceEntity _workspace() => WorkspaceEntity(
      id: 'ws',
      name: 'WS',
      orgId: 'org',
      githubOrgLogin: 'org',
      repositoryName: 'repo',
      adminId: '99',
      adminUids: const ['99'],
      memberUids: const ['1', '2'],
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
    );

void main() {
  test('developers cannot initiate calls', () {
    final members = [
      _Member(
        uid: '1',
        role: RepoRoles.developer.label,
        teamRoles: {'1': RepoRoles.developer.label},
      ),
    ];
    expect(
      AccessControl.canInitiateTeamCall(
        workspace: _workspace(),
        team: _team(),
        githubId: '1',
        members: members,
      ),
      isFalse,
    );
  });

  test('team leads can initiate calls', () {
    expect(
      AccessControl.canInitiateTeamCall(
        workspace: _workspace(),
        team: _team(),
        githubId: '2',
      ),
      isTrue,
    );
  });
}
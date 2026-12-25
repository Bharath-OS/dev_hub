import 'package:dev_hub/core/constants/repo_roles.dart';
import 'package:dev_hub/features/membership/data/data%20source/remote/membership_firestore_datasource.dart';
import 'package:dev_hub/features/membership/data/data%20source/remote/membership_github_datasource_impl.dart';
import 'package:dev_hub/features/membership/data/model/invited_user_model.dart';
import 'package:dev_hub/features/membership/data/model/member_model.dart';
import 'package:dev_hub/features/membership/data/repository/membership_repository_impl.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/membership/domain/usecases/add_repo_collaborator_usecase.dart';
import 'package:dev_hub/features/membership/domain/usecases/invite_member_to_workspace_usecase.dart';
import 'package:dev_hub/features/membership/params/invitation_params.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingGitHub implements MembershipGithubDatasource {
  int teamMembershipCalls = 0;
  int removeTeamCalls = 0;
  int repoAccessCalls = 0;

  @override
  Future<String> addOrUpdateTeamMembership({
    required String orgName,
    required String teamSlug,
    required String username,
    required String role,
  }) async {
    teamMembershipCalls++;
    throw Exception('GitHub team membership should not run');
  }

  @override
  Future<void> removeTeamMembership({
    required String orgName,
    required String teamSlug,
    required String username,
  }) async {
    removeTeamCalls++;
    throw Exception('GitHub team removal should not run');
  }

  @override
  Future<String> getTeamMembershipRole({
    required String orgName,
    required String teamSlug,
    required String username,
  }) async {
    teamMembershipCalls++;
    throw Exception('GitHub team lookup should not run');
  }

  @override
  Future<MemberEntity?> giveRepoAccess({
    required String username,
    required String role,
    required String ownerName,
    required String repoName,
    required String workspaceId,
    required String invitedBy,
  }) async {
    repoAccessCalls++;
    return null;
  }

  @override
  Future<String> getUserRepoPermission({
    required String orgNameWithRepoName,
    required String username,
  }) async => '';

  @override
  Future<InvitedUserModel?> fetchGithubUserProfile({
    required String username,
  }) async => null;

  @override
  Future<List<InvitedUserModel>> searchUserFromGitHub(
    String searchQuery,
  ) async => [];

  @override
  Future<bool> checkRepoAccess({
    required String orgNameWithRepoName,
    required username,
    required userRole,
  }) async => false;
}

class _MemoryMembers implements MembershipFirestoreDatasource {
  final Map<String, MemberModel> members = {};
  final Set<String> teamLinks = {};
  bool offline = false;

  String _key(String workspaceId, String uid) => '$workspaceId/$uid';

  @override
  Future<MemberModel> upsertWorkspaceMember({
    required MemberModel member,
    String? teamId,
    String? teamRole,
  }) async {
    if (offline) throw Exception('offline');
    final existing = members[_key(member.workspaceId, member.uid)];
    final teamIds = {...?existing?.teamIds, ...member.teamIds};
    if (teamId != null && teamId.isNotEmpty) teamIds.add(teamId);
    final stored = MemberModel(
      uid: member.uid,
      memberName: member.memberName,
      memberEmail: member.memberEmail,
      memberAvatarUrl: member.memberAvatarUrl,
      role: teamRole ?? member.role,
      joinedAt: member.joinedAt,
      githubUsername: member.githubUsername,
      workspaceId: member.workspaceId,
      invitedBy: member.invitedBy,
      teamIds: teamIds.toList(),
      teamRoles: {
        ...?existing?.teamRoles,
        ...member.teamRoles,
        if (teamId != null && teamRole != null) teamId: teamRole,
      },
    );
    members[_key(member.workspaceId, member.uid)] = stored;
    return stored;
  }

  @override
  Future<MemberModel?> findMemberByUsername({
    required String workspaceId,
    required String username,
  }) async {
    for (final member in members.values) {
      if (member.workspaceId == workspaceId &&
          member.githubUsername.toLowerCase() == username.toLowerCase()) {
        return member;
      }
    }
    return null;
  }

  @override
  Future<MemberModel?> findMemberByUid({
    required String workspaceId,
    required String uid,
  }) async => members[_key(workspaceId, uid)];

  @override
  Future<void> addMemberIdToTeam({
    required String workspaceId,
    required String teamId,
    required String memberGithubId,
    required bool isTeamLead,
  }) async {
    teamLinks.add('$workspaceId/$teamId/$memberGithubId');
  }

  @override
  Future<bool> workspaceMemberOnTeam({
    required String workspaceId,
    required String teamId,
    required String memberUid,
  }) async {
    final member = members[_key(workspaceId, memberUid)];
    return member?.teamIds.contains(teamId) ?? false;
  }

  @override
  Future<void> removeMemberFromTeam({
    required String workspaceId,
    required String teamId,
    required String memberUid,
    required String username,
  }) async {
    teamLinks.remove('$workspaceId/$teamId/$memberUid');
    final existing = members[_key(workspaceId, memberUid)];
    if (existing == null) return;
    final nextIds = existing.teamIds.where((id) => id != teamId).toList();
    if (nextIds.isEmpty) {
      members.remove(_key(workspaceId, memberUid));
      return;
    }
    members[_key(workspaceId, memberUid)] = MemberModel(
      uid: existing.uid,
      memberName: existing.memberName,
      memberEmail: existing.memberEmail,
      memberAvatarUrl: existing.memberAvatarUrl,
      role: existing.role,
      joinedAt: existing.joinedAt,
      githubUsername: existing.githubUsername,
      workspaceId: existing.workspaceId,
      invitedBy: existing.invitedBy,
      teamIds: nextIds,
      teamRoles: Map<String, String>.from(existing.teamRoles)..remove(teamId),
    );
  }

  @override
  Future<void> updateTeamMemberRole({
    required String workspaceId,
    required String teamId,
    required String memberUid,
    required String role,
    required bool isTeamLead,
  }) async {
    final existing = members[_key(workspaceId, memberUid)];
    if (existing == null) return;
    members[_key(workspaceId, memberUid)] = MemberModel(
      uid: existing.uid,
      memberName: existing.memberName,
      memberEmail: existing.memberEmail,
      memberAvatarUrl: existing.memberAvatarUrl,
      role: role,
      joinedAt: existing.joinedAt,
      githubUsername: existing.githubUsername,
      workspaceId: existing.workspaceId,
      invitedBy: existing.invitedBy,
      teamIds: existing.teamIds,
      teamRoles: {...existing.teamRoles, teamId: role},
    );
  }

  @override
  Future<int> reconcileWorkspaceMembersFromTeams({
    required String workspaceId,
  }) async => 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

InvitationParams _invite({
  String username = 'sam',
  String? teamId = '11',
  String? teamSlug,
  String workspaceId = 'ws-a',
  RepoRoles role = RepoRoles.developer,
}) {
  return InvitationParams(
    userName: username,
    inviteeId: 7,
    workspaceId: workspaceId,
    teamId: teamId,
    teamSlug: teamSlug,
    repoRole: role,
    memberName: 'Sam',
    orgName: 'acme',
    ownerName: 'acme',
    repoName: 'app',
  );
}

void main() {
  late _RecordingGitHub github;
  late _MemoryMembers store;
  late MembershipRepositoryImpl repo;

  setUp(() {
    github = _RecordingGitHub();
    store = _MemoryMembers();
    repo = MembershipRepositoryImpl(
      gitHubApiService: github,
      remoteDatabaseService: store,
    );
  });

  test(
    'team invite stores the member in Firestore without a GitHub team slug',
    () async {
      final result = await repo.addTeamMember(_invite(teamSlug: ''));
      expect(result.isRight(), isTrue);
      expect(github.teamMembershipCalls, 0);
      expect(github.repoAccessCalls, 0);
      expect(store.members['ws-a/7']?.teamIds, contains('11'));
    },
  );

  test('same person can join Frontend teams in two workspaces', () async {
    final a = await repo.addTeamMember(_invite(workspaceId: 'ws-a'));
    final b = await repo.addTeamMember(
      _invite(workspaceId: 'ws-b', teamId: '22'),
    );
    expect(a.isRight(), isTrue);
    expect(b.isRight(), isTrue);
    expect(store.members.containsKey('ws-a/7'), isTrue);
    expect(store.members.containsKey('ws-b/7'), isTrue);
  });

  test(
    'inviting the same role twice returns a plain duplicate message',
    () async {
      await repo.addTeamMember(_invite());
      final again = await repo.addTeamMember(_invite());
      expect(again.isLeft(), isTrue);
      again.fold(
        (failure) => expect(failure.message.toLowerCase(), contains('already')),
        (_) => fail('expected duplicate'),
      );
    },
  );

  test('missing username is rejected', () async {
    final result = await repo.addTeamMember(_invite(username: '  '));
    expect(result.isLeft(), isTrue);
  });

  test('offline Firestore write becomes a failure', () async {
    store.offline = true;
    final result = await repo.addTeamMember(_invite());
    expect(result.isLeft(), isTrue);
  });

  test(
    'workspace invite adds Firestore membership without repo access',
    () async {
      final useCase = InviteMemberToWorkspaceUseCase(repo);
      final result = await useCase.call(_invite(teamId: null, teamSlug: null));
      expect(result.isRight(), isTrue);
      expect(github.repoAccessCalls, 0);
      expect(github.teamMembershipCalls, 0);
      expect(store.members['ws-a/7'], isNotNull);
    },
  );

  test('remove and role update stay in Firestore', () async {
    await repo.addTeamMember(_invite());
    final removed = await repo.removeTeamMember(
      orgName: 'acme',
      teamSlug: '',
      workspaceId: 'ws-a',
      teamId: '11',
      memberUid: '7',
      username: 'sam',
    );
    expect(removed.isRight(), isTrue);
    expect(github.removeTeamCalls, 0);

    await repo.addTeamMember(_invite());
    final updated = await repo.updateTeamMemberRole(
      orgName: 'acme',
      teamSlug: '',
      workspaceId: 'ws-a',
      teamId: '11',
      memberUid: '7',
      username: 'sam',
      role: RepoRoles.teamLead,
      owner: 'acme',
      repo: 'app',
    );
    expect(updated.isRight(), isTrue);
    expect(github.teamMembershipCalls, 0);
    expect(github.repoAccessCalls, 0);
    expect(store.members['ws-a/7']?.teamRoles['11'], 'Team Lead');
  });

  test(
    'AddRepoCollaboratorUseCase grants repository access separately',
    () async {
      final useCase = AddRepoCollaboratorUseCase(repo);
      final result = await useCase.call(
        _invite(teamId: null, role: RepoRoles.developer),
      );
      expect(result.isRight(), isTrue);
      expect(github.repoAccessCalls, 1);
    },
  );

  test(
    'AddRepoCollaboratorUseCase rejects missing repository details',
    () async {
      final useCase = AddRepoCollaboratorUseCase(repo);
      final result = await useCase.call(
        InvitationParams(userName: 'sam', repoRole: RepoRoles.developer),
      );
      expect(result.isLeft(), isTrue);
      expect(github.repoAccessCalls, 0);
    },
  );
}

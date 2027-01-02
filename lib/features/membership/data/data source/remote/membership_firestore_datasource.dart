import 'package:dev_hub/features/membership/data/model/member_model.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';

abstract interface class MembershipFirestoreDatasource {
  /// Upserts `Workspaces/{workspaceId}/Members/{uid}` identity fields and
  /// always `arrayUnion`s the uid into workspace `memberUids`.
  ///
  /// When [teamId] is set, also `arrayUnion`s it into `team_ids` and sets
  /// `team_roles[teamId]` to [teamRole] (or [member.role]).
  Future<MemberModel> upsertWorkspaceMember({
    required MemberModel member,
    String? teamId,
    String? teamRole,
  });

  /// Looks up an already-granted member of [workspaceId] by GitHub [username].
  /// Returns null when the member has no document yet.
  Future<MemberModel?> findMemberByUsername({
    required String workspaceId,
    required String username,
  });

  /// Reads a workspace member doc by GitHub uid. Null if missing.
  Future<MemberModel?> findMemberByUid({
    required String workspaceId,
    required String uid,
  });

  /// Updates only the legacy `role` field of an existing member document.
  Future<void> updateMemberRole({
    required String workspaceId,
    required String uid,
    required String role,
  });

  /// Streams every member document of [workspaceId] from the
  /// `Workspaces/{workspaceId}/Members` sub-collection.
  Future<Stream<List<MemberEntity>>> getMembers(String workspaceId);

  /// Deletes the member document matching [username] from every workspace's
  /// `Members` sub-collection and strips the member id from each workspace's
  /// `memberUids` index. Returns the number of member documents removed.
  Future<int> removeMemberFromAllWorkspaces({required String username});

  /// Records [memberGithubId] on the team doc `member ids` / `team lead ids`
  /// arrays (same stable id scheme as workspace `memberUids`).
  Future<void> addMemberIdToTeam({
    required String workspaceId,
    required String teamId,
    required String memberGithubId,
    required bool isTeamLead,
  });

  /// True when the workspace Member doc lists [teamId] in `team_ids`.
  Future<bool> workspaceMemberOnTeam({
    required String workspaceId,
    required String teamId,
    required String memberUid,
  });

  /// Streams workspace Members whose `team_ids` array-contains [teamId].
  Future<Stream<List<MemberEntity>>> getTeamMembers({
    required String workspaceId,
    required String teamId,
  });

  /// Removes [teamId] from the member's `team_ids` / `team_roles`, strips team
  /// index arrays, and deletes the workspace Member + `memberUids` entry when
  /// the member has no remaining teams.
  Future<void> removeMemberFromTeam({
    required String workspaceId,
    required String teamId,
    required String memberUid,
    required String username,
  });

  /// Fully removes a member from [workspaceId]: strips every team index array,
  /// deletes `Members/{uid}`, and removes the id from workspace `memberUids`.
  Future<void> removeMemberFromWorkspace({
    required String workspaceId,
    required String memberUid,
    required String username,
  });

  /// Updates `team_roles[teamId]` (and legacy `role`) plus lead index arrays.
  Future<void> updateTeamMemberRole({
    required String workspaceId,
    required String teamId,
    required String memberUid,
    required String role,
    required bool isTeamLead,
  });

  /// Merges legacy `Teams/*/Members` docs into workspace Members + team_ids.
  /// Returns how many member docs were upserted/updated.
  Future<int> reconcileWorkspaceMembersFromTeams({
    required String workspaceId,
  });

  /// Rebuilds workspace `teamLeadIds` from every team's `team lead ids`.
  Future<void> syncWorkspaceTeamLeadIds({required String workspaceId});
}

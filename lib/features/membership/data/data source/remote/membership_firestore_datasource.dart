import 'package:dev_hub/features/membership/data/model/member_model.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';

abstract interface class MembershipFirestoreDatasource {
  Future<MemberModel> addMember(MemberModel member);

  /// Looks up an already-granted member of [workspaceId] by GitHub [username].
  /// Returns null when the member has no document yet.
  Future<MemberModel?> findMemberByUsername({
    required String workspaceId,
    required String username,
  });

  /// Updates only the `role` field of an existing member document.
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

  /// Records [username] on the Firestore team document after a successful
  /// GitHub team membership invite. Updates member arrays and count.
  Future<void> addUsernameToTeam({
    required String workspaceId,
    required String teamId,
    required String username,
    required bool isTeamLead,
  });

  /// Writes a member doc under
  /// `Workspaces/{workspaceId}/Teams/{teamId}/Members/{uid}`.
  Future<MemberModel> addTeamMemberDocument({
    required String workspaceId,
    required String teamId,
    required MemberModel member,
  });

  /// True when `Teams/{teamId}/Members/{memberUid}` already exists.
  Future<bool> teamMemberDocumentExists({
    required String workspaceId,
    required String teamId,
    required String memberUid,
  });

  /// Streams team-scoped members from
  /// `Workspaces/{workspaceId}/Teams/{teamId}/Members`.
  Future<Stream<List<MemberEntity>>> getTeamMembers({
    required String workspaceId,
    required String teamId,
  });

  /// Deletes the team Members doc and strips [username] from team arrays.
  Future<void> removeMemberFromTeam({
    required String workspaceId,
    required String teamId,
    required String memberUid,
    required String username,
  });

  /// Updates the role field on the team Members document.
  Future<void> updateTeamMemberRole({
    required String workspaceId,
    required String teamId,
    required String memberUid,
    required String role,
    required String username,
    required bool isTeamLead,
  });
}

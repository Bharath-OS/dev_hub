import 'package:dev_hub/core/constants/repo_roles.dart';
import 'package:dev_hub/features/membership/domain/entity/invited_user_entity.dart';
import 'package:dev_hub/features/membership/domain/entity/invite_member_result.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/membership/params/invitation_params.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';

abstract interface class MembershipRepository {
  Future<Either<Failure, List<InvitedUserEntity>>> searchUser(
    String searchQuery,
  );

  Future<Either<Failure, bool>> checkRepoAccess({
    required String orgNameWithRepoName,
    required String username,
    required String userRole,
  });

  /// Grants or updates [params.userName]'s repository access for
  /// [params.repoName]. Handles the three access cases:
  ///  • already has the same role → returns success without calling GitHub,
  ///  • already has a different role → updates GitHub role + Firestore,
  ///  • no access yet → grants access + creates the Firestore member document.
  Future<Either<Failure, MemberAddedSuccess>> addRepositoryCollaborator(
    InvitationParams params,
  );

  /// Adds [params.userName] to the GitHub team in [params.teamSlug] using the
  /// team membership role derived from [params.repoRole] (`member` /
  /// `maintainer`). Mirrors the member into `Workspaces/{id}/Members` with
  /// `team_ids` / `team_roles` (and team index arrays). Repo access is
  /// inherited from the team's base permission.
  Future<Either<Failure, MemberAddedSuccess>> addTeamMember(
    InvitationParams params,
  );

  /// Adds [params.userName] to the workspace in Firestore only.
  /// Repository access is a separate collaborator grant.
  Future<Either<Failure, MemberAddedSuccess>> addWorkspaceMember(
    InvitationParams params,
  );

  /// Removes [username] from the GitHub team and drops [teamId] from their
  /// workspace Member doc (`team_ids` / `team_roles`). Deletes the workspace
  /// Member + `memberUids` entry when they have no remaining teams.
  Future<Either<Failure, void>> removeTeamMember({
    required String orgName,
    required String teamSlug,
    required String workspaceId,
    required String teamId,
    required String memberUid,
    required String username,
  });

  /// Updates GitHub team membership role (and linked-repo collaborator
  /// permission when [owner]/[repo] are set), then Firestore `team_roles`.
  Future<Either<Failure, void>> updateTeamMemberRole({
    required String orgName,
    required String teamSlug,
    required String workspaceId,
    required String teamId,
    required String memberUid,
    required String username,
    required RepoRoles role,
    String? owner,
    String? repo,
  });

  /// Streams the members of [workspaceId] from Firestore.
  Future<Either<Failure, Stream<List<MemberEntity>>>> getWorkspaceMembers(
    String workspaceId,
  );

  /// Streams workspace Members whose `team_ids` contains [teamId].
  Future<Either<Failure, Stream<List<MemberEntity>>>> getTeamMembers({
    required String workspaceId,
    required String teamId,
  });

  /// Ensures the current user is on the workspace Members doc with [teamId]
  /// in `team_ids` plus team index arrays (no GitHub call).
  Future<Either<Failure, void>> ensureLocalTeamMember({
    required String workspaceId,
    required String teamId,
    required String memberUid,
    required String username,
    required String displayName,
    required String avatarUrl,
    required String email,
    required String role,
    required bool isTeamLead,
  });
}

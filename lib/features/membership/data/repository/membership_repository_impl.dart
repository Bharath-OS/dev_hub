import 'package:dev_hub/core/constants/repo_roles.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/membership/data/data%20source/remote/membership_firestore_datasource.dart';
import 'package:dev_hub/features/membership/data/data%20source/remote/membership_github_datasource_impl.dart';
import 'package:dev_hub/features/membership/data/model/member_model.dart';
import 'package:dev_hub/features/membership/domain/entity/invite_member_result.dart';
import 'package:dev_hub/features/membership/domain/entity/invited_user_entity.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/membership/domain/repository/membership_repository.dart';
import 'package:dev_hub/features/membership/params/invitation_params.dart';
import 'package:fpdart/fpdart.dart';

class MembershipRepositoryImpl implements MembershipRepository {
  final MembershipGithubDatasource _gitHubApiService;
  final MembershipFirestoreDatasource _remoteDatabaseService;

  MembershipRepositoryImpl({
    required this._gitHubApiService,
    required this._remoteDatabaseService,
  });
  @override
  Future<Either<Failure, List<InvitedUserEntity>>> searchUser(
    String searchQuery,
  ) async {
    try {
      final response = await _gitHubApiService.searchUserFromGitHub(
        searchQuery,
      );
      return right(response);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, MemberAddedSuccess>> addRepositoryCollaborator(
    InvitationParams params,
  ) async {
    final username = params.userName ?? '';
    final requestedRole = params.repoRole?.apiValue ?? '';
    final requestedRoleLabel = params.repoRole?.label ?? requestedRole;
    final workspaceId = params.workspaceId ?? '';
    final orgNameWithRepo =
        '${params.ownerName}/${params.repoName?.split('/').last}';

    try {
      // Authoritative check of the user's current permission on the repository.
      // This catches users who already hold the requested role even when they
      // have no Firestore document (e.g. granted access out-of-band).
      final currentPermission = await _gitHubApiService.getUserRepoPermission(
        orgNameWithRepoName: orgNameWithRepo,
        username: username,
      );

      if (currentPermission.isNotEmpty && currentPermission == requestedRole) {
        return left(
          Failure(
            'The member @$username already has ${params.repoRole?.label ?? requestedRole} access on this repository. '
            'Choose a different role to change their access level.',
          ),
        );
      }

      final existing = await _remoteDatabaseService.findMemberByUsername(
        workspaceId: workspaceId,
        username: username,
      );

      // Returns a parsed collaborator for 200/201 responses, or null for the
      // body-less 204 that GitHub returns when adding an org member directly.
      final memberFromGitHub = await _gitHubApiService.giveRepoAccess(
        username: username,
        role: requestedRole,
        ownerName: params.ownerName!,
        repoName: params.repoName!,
        workspaceId: workspaceId,
        invitedBy: params.invitedBy ?? '',
      );

      // GitHub does not include the numeric user id or email in a 204 response,
      // so fetch the authoritative profile (id + public email) separately.
      final githubProfile = await _gitHubApiService.fetchGithubUserProfile(
        username: username,
      );

      // Firestore stores the GitHub numeric id as document id.
      final githubUserId = (githubProfile?.inviteeId ?? 0) > 0
          ? githubProfile!.inviteeId.toString()
          : (params.inviteeId ?? 0) > 0
          ? params.inviteeId.toString()
          : username;
      final displayName = params.memberName.isNotEmpty
          ? params.memberName
          : (githubProfile?.fullName.isNotEmpty ?? false)
          ? githubProfile!.fullName
          : username;
      final memberEmail = params.memberEmail.isNotEmpty
          ? params.memberEmail
          : (githubProfile?.email ?? '');
      final memberAvatar = params.memberAvatarUrl.isNotEmpty
          ? params.memberAvatarUrl
          : (githubProfile?.avatarUrl ?? '');

      // Firestore stores the display label (e.g. "Developer", "Team Lead"),
      // while the GitHub API value stays limited to the collaborator call.
      final grantedMember = (memberFromGitHub as MemberModel?)?.copyWith(
            uid: githubUserId,
            role: requestedRoleLabel,
            memberName: displayName,
            memberEmail: memberEmail,
            memberAvatarUrl: memberAvatar,
          ) ??
          MemberModel(
            uid: githubUserId,
            memberName: displayName,
            memberEmail: memberEmail,
            memberAvatarUrl: memberAvatar,
            role: requestedRoleLabel,
            joinedAt: DateTime.now(),
            githubUsername: username,
            workspaceId: workspaceId,
            invitedBy: params.invitedBy ?? '',
          );

      if (existing != null) {
        // The member already had a (different) role: GitHub updated the
        // collaborator permission, so keep the Firestore document in sync.
        await _remoteDatabaseService.updateMemberRole(
          workspaceId: workspaceId,
          uid: existing.uid,
          role: requestedRoleLabel,
        );
        final updated = existing.copyWith(role: requestedRoleLabel);
        return right(
          MemberAddedSuccess(
            updated,
            message: "@$username's access level was updated to $requestedRoleLabel.",
          ),
        );
      }

      // New collaborator: create the Firestore member document.
      final member = await _remoteDatabaseService.addMember(
        InvitationParams.toMemberModel(grantedMember),
      );
      return right(
        MemberAddedSuccess(
          member,
          message: '@$username was granted $requestedRoleLabel access.',
        ),
      );
    } on Failure catch (failure) {
      return left(failure);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, MemberAddedSuccess>> addTeamMember(
    InvitationParams params,
  ) async {
    final username = params.userName ?? '';
    final orgName = params.orgName ?? params.ownerName ?? '';
    final teamSlug = params.teamSlug ?? '';
    final workspaceId = params.workspaceId ?? '';
    final teamId = params.teamId ?? '';
    final role = params.repoRole ?? RepoRoles.developer;
    final membershipRole = role.githubTeamMembershipRole;
    final roleLabel = role.label;

    if (username.isEmpty || orgName.isEmpty || teamSlug.isEmpty) {
      return left(
        Failure('Missing org, team, or username for team invitation.'),
      );
    }

    try {
      final existingMembershipRole =
          await _gitHubApiService.getTeamMembershipRole(
        orgName: orgName,
        teamSlug: teamSlug,
        username: username,
      );

      if (existingMembershipRole.isNotEmpty &&
          existingMembershipRole == membershipRole) {
        return left(
          Failure(
            '@$username is already a $membershipRole of this team. '
            'Choose a different role to change their membership.',
          ),
        );
      }

      final membershipState =
          await _gitHubApiService.addOrUpdateTeamMembership(
        orgName: orgName,
        teamSlug: teamSlug,
        username: username,
        role: membershipRole,
      );

      final githubProfile = await _gitHubApiService.fetchGithubUserProfile(
        username: username,
      );

      final githubUserId = (githubProfile?.inviteeId ?? 0) > 0
          ? githubProfile!.inviteeId.toString()
          : (params.inviteeId ?? 0) > 0
              ? params.inviteeId.toString()
              : username;
      final displayName = params.memberName.isNotEmpty
          ? params.memberName
          : (githubProfile?.fullName.isNotEmpty ?? false)
              ? githubProfile!.fullName
              : username;
      final memberEmail = params.memberEmail.isNotEmpty
          ? params.memberEmail
          : (githubProfile?.email ?? '');
      final memberAvatar = params.memberAvatarUrl.isNotEmpty
          ? params.memberAvatarUrl
          : (githubProfile?.avatarUrl ?? '');

      final existing = await _remoteDatabaseService.findMemberByUsername(
        workspaceId: workspaceId,
        username: username,
      );

      late final MemberEntity storedMember;
      if (existing != null) {
        await _remoteDatabaseService.updateMemberRole(
          workspaceId: workspaceId,
          uid: existing.uid,
          role: roleLabel,
        );
        storedMember = existing.copyWith(role: roleLabel);
      } else {
        storedMember = await _remoteDatabaseService.addMember(
          InvitationParams.toMemberModel(
            MemberModel(
              uid: githubUserId,
              memberName: displayName,
              memberEmail: memberEmail,
              memberAvatarUrl: memberAvatar,
              role: roleLabel,
              joinedAt: DateTime.now(),
              githubUsername: username,
              workspaceId: workspaceId,
              invitedBy: params.invitedBy ?? '',
            ),
          ),
        );
      }

      if (workspaceId.isNotEmpty && teamId.isNotEmpty) {
        await _remoteDatabaseService.addUsernameToTeam(
          workspaceId: workspaceId,
          teamId: teamId,
          username: username,
          isTeamLead: role.isTeamLead,
        );
        final teamMember = storedMember is MemberModel
            ? storedMember
            : MemberModel(
                uid: storedMember.uid,
                memberName: storedMember.memberName,
                memberEmail: storedMember.memberEmail,
                memberAvatarUrl: storedMember.memberAvatarUrl,
                role: roleLabel,
                joinedAt: storedMember.joinedAt,
                githubUsername: username,
                workspaceId: workspaceId,
                invitedBy: params.invitedBy ?? '',
              );
        await _remoteDatabaseService.addTeamMemberDocument(
          workspaceId: workspaceId,
          teamId: teamId,
          member: teamMember.copyWith(role: roleLabel),
        );
      }

      final pendingNote = membershipState == 'pending'
          ? ' Invitation is pending until @$username accepts.'
          : '';
      return right(
        MemberAddedSuccess(
          storedMember,
          message:
              '@$username was added to the team as $roleLabel.$pendingNote',
        ),
      );
    } on Failure catch (failure) {
      return left(failure);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> removeTeamMember({
    required String orgName,
    required String teamSlug,
    required String workspaceId,
    required String teamId,
    required String memberUid,
    required String username,
  }) async {
    try {
      await _gitHubApiService.removeTeamMembership(
        orgName: orgName,
        teamSlug: teamSlug,
        username: username,
      );
      await _remoteDatabaseService.removeMemberFromTeam(
        workspaceId: workspaceId,
        teamId: teamId,
        memberUid: memberUid,
        username: username,
      );
      return right(null);
    } on Failure catch (failure) {
      return left(failure);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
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
  }) async {
    try {
      if (orgName.trim().isEmpty || teamSlug.trim().isEmpty) {
        return left(
          Failure(
            'Cannot update GitHub role: team is missing organization or slug.',
          ),
        );
      }

      // 1) GitHub team membership role (`member` | `maintainer`).
      await _gitHubApiService.addOrUpdateTeamMembership(
        orgName: orgName,
        teamSlug: teamSlug,
        username: username,
        role: role.githubTeamMembershipRole,
      );

      // 2) Linked-repo collaborator permission (`pull` | `maintain` | …)
      // so the change is visible on the repository as well as the team.
      final repoOwner = (owner ?? '').trim();
      final repoName = (repo ?? '').trim();
      if (repoOwner.isNotEmpty && repoName.isNotEmpty) {
        await _gitHubApiService.giveRepoAccess(
          username: username,
          role: role.apiValue,
          ownerName: repoOwner,
          repoName: repoName,
          workspaceId: workspaceId,
          invitedBy: '',
        );
      }

      // 3) Firestore only after GitHub succeeds.
      await _remoteDatabaseService.updateTeamMemberRole(
        workspaceId: workspaceId,
        teamId: teamId,
        memberUid: memberUid,
        role: role.label,
        username: username,
        isTeamLead: role.isTeamLead,
      );
      final existing = await _remoteDatabaseService.findMemberByUsername(
        workspaceId: workspaceId,
        username: username,
      );
      if (existing != null) {
        await _remoteDatabaseService.updateMemberRole(
          workspaceId: workspaceId,
          uid: existing.uid,
          role: role.label,
        );
      }
      return right(null);
    } on Failure catch (failure) {
      return left(failure);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, Stream<List<MemberEntity>>>> getTeamMembers({
    required String workspaceId,
    required String teamId,
  }) async {
    try {
      final stream = await _remoteDatabaseService.getTeamMembers(
        workspaceId: workspaceId,
        teamId: teamId,
      );
      return right(stream);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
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
  }) async {
    try {
      final exists = await _remoteDatabaseService.teamMemberDocumentExists(
        workspaceId: workspaceId,
        teamId: teamId,
        memberUid: memberUid,
      );
      if (!exists) {
        await _remoteDatabaseService.addTeamMemberDocument(
          workspaceId: workspaceId,
          teamId: teamId,
          member: MemberModel(
            uid: memberUid,
            memberName: displayName.isNotEmpty ? displayName : username,
            memberEmail: email,
            memberAvatarUrl: avatarUrl,
            role: role,
            joinedAt: DateTime.now(),
            githubUsername: username,
            workspaceId: workspaceId,
            invitedBy: null,
          ),
        );
      }
      await _remoteDatabaseService.addUsernameToTeam(
        workspaceId: workspaceId,
        teamId: teamId,
        username: username,
        isTeamLead: isTeamLead,
      );
      return right(null);
    } on Failure catch (failure) {
      return left(failure);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> checkRepoAccess({
    required String orgNameWithRepoName,
    required String username,
    required String userRole,
  }) async {
    try {
      final repoAccessCheck = await _gitHubApiService.checkRepoAccess(
        orgNameWithRepoName: orgNameWithRepoName,
        username: username,
        userRole: userRole,
      );
      return right(repoAccessCheck);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, Stream<List<MemberEntity>>>> getWorkspaceMembers(
    String workspaceId,
  ) async {
    try {
      final stream = await _remoteDatabaseService.getMembers(workspaceId);
      return right(stream);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }
}
import 'package:dev_hub/core/constants/repo_roles.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/membership/data/data%20source/remote/membership_firestore_datasource.dart';
import 'package:dev_hub/features/membership/data/data%20source/remote/membership_github_datasource_impl.dart';
import 'package:dev_hub/features/membership/data/data%20source/remote/repo_collaborator_datasource.dart';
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
  final RepoCollaboratorDatasource? _collaboratorDatasource;

  /// Workspaces already migrated from legacy `Teams/*/Members` this session.
  final Set<String> _reconciledWorkspaceIds = {};

  MembershipRepositoryImpl({
    required this._gitHubApiService,
    required this._remoteDatabaseService,
    this._collaboratorDatasource,
  });

  Future<void> _reconcileOnce(String workspaceId) async {
    if (workspaceId.isEmpty || _reconciledWorkspaceIds.contains(workspaceId)) {
      return;
    }
    try {
      await _remoteDatabaseService.reconcileWorkspaceMembersFromTeams(
        workspaceId: workspaceId,
      );
      _reconciledWorkspaceIds.add(workspaceId);
    } catch (_) {
      // Non-fatal: streams still serve whatever is already in workspace Members.
    }
  }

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
    final username = params.userName?.trim() ?? '';
    final requestedRole = params.repoRole?.apiValue ?? '';
    final requestedRoleLabel = params.repoRole?.label ?? requestedRole;
    final workspaceId = params.workspaceId?.trim() ?? '';
    final owner = params.ownerName?.trim() ?? '';
    final repo = params.repoName?.trim().split('/').last ?? '';
    if (username.isEmpty ||
        owner.isEmpty ||
        repo.isEmpty ||
        workspaceId.isEmpty) {
      return left(
        Failure(
          'Username, repository, and workspace are required to grant repository access.',
        ),
      );
    }
    final orgNameWithRepo = '$owner/$repo';

    try {
      final collaboratorDatasource = _collaboratorDatasource;
      MemberEntity? memberFromGitHub;
      if (collaboratorDatasource != null) {
        await collaboratorDatasource.grant(
          workspaceId: workspaceId,
          owner: owner,
          repo: repo,
          username: username,
          permission: requestedRole,
        );
      } else {
        // Authoritative check of the user's current permission on the repository.
        final currentPermission = await _gitHubApiService.getUserRepoPermission(
          orgNameWithRepoName: orgNameWithRepo,
          username: username,
        );

        if (currentPermission.isNotEmpty &&
            currentPermission == requestedRole) {
          return left(
            Failure(
              'The member @$username already has ${params.repoRole?.label ?? requestedRole} access on this repository. '
              'Choose a different role to change their access level.',
            ),
          );
        }

        memberFromGitHub = await _gitHubApiService.giveRepoAccess(
          username: username,
          role: requestedRole,
          ownerName: owner,
          repoName: repo,
          workspaceId: workspaceId,
          invitedBy: params.invitedBy ?? '',
        );
      }

      final existing = await _remoteDatabaseService.findMemberByUsername(
        workspaceId: workspaceId,
        username: username,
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
      final grantedMember =
          (memberFromGitHub as MemberModel?)?.copyWith(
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
            message:
                "@$username's access level was updated to $requestedRoleLabel.",
          ),
        );
      }

      final member = await _remoteDatabaseService.upsertWorkspaceMember(
        member: InvitationParams.toMemberModel(grantedMember),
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
  Future<Either<Failure, MemberAddedSuccess>> addWorkspaceMember(
    InvitationParams params,
  ) {
    return _storeMember(params, teamId: null);
  }

  @override
  Future<Either<Failure, MemberAddedSuccess>> addTeamMember(
    InvitationParams params,
  ) async {
    final teamId = params.teamId?.trim() ?? '';
    if (teamId.isEmpty) {
      return left(Failure('This invite is missing a team.'));
    }
    return _storeMember(params, teamId: teamId);
  }

  Future<Either<Failure, MemberAddedSuccess>> _storeMember(
    InvitationParams params, {
    required String? teamId,
  }) async {
    final username = params.userName?.trim() ?? '';
    final workspaceId = params.workspaceId?.trim() ?? '';
    final role = params.repoRole ?? RepoRoles.developer;
    final roleLabel = role.label;

    if (username.isEmpty || workspaceId.isEmpty) {
      return left(
        Failure('Username and workspace are required to add a member.'),
      );
    }

    try {
      final existing = await _remoteDatabaseService.findMemberByUsername(
        workspaceId: workspaceId,
        username: username,
      );
      if (teamId != null &&
          existing != null &&
          existing.teamIds.contains(teamId) &&
          (existing.teamRoles[teamId] ?? existing.role) == roleLabel) {
        return left(
          Failure(
            '@$username is already a $roleLabel on this team. '
            'Choose a different role to change their membership.',
          ),
        );
      }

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

      final memberModel = MemberModel(
        uid: githubUserId,
        memberName: displayName,
        memberEmail: memberEmail,
        memberAvatarUrl: memberAvatar,
        role: roleLabel,
        joinedAt: DateTime.now(),
        githubUsername: username,
        workspaceId: workspaceId,
        invitedBy: params.invitedBy ?? '',
        teamIds: teamId != null ? [teamId] : const [],
        teamRoles: teamId != null ? {teamId: roleLabel} : const {},
      );

      final storedMember = await _remoteDatabaseService.upsertWorkspaceMember(
        member: memberModel,
        teamId: teamId,
        teamRole: teamId != null ? roleLabel : null,
      );

      if (teamId != null) {
        await _remoteDatabaseService.addMemberIdToTeam(
          workspaceId: workspaceId,
          teamId: teamId,
          memberGithubId: githubUserId,
          isTeamLead: role.isTeamLead,
        );
      }

      final message = teamId != null
          ? '@$username was added to the team as $roleLabel.'
          : '@$username was added to the workspace as $roleLabel.';
      return right(MemberAddedSuccess(storedMember, message: message));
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
      if (workspaceId.trim().isEmpty || teamId.trim().isEmpty) {
        return left(Failure('This team role cannot be updated yet.'));
      }

      await _remoteDatabaseService.updateTeamMemberRole(
        workspaceId: workspaceId,
        teamId: teamId,
        memberUid: memberUid,
        role: role.label,
        isTeamLead: role.isTeamLead,
      );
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
      await _reconcileOnce(workspaceId);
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
      final onTeam = await _remoteDatabaseService.workspaceMemberOnTeam(
        workspaceId: workspaceId,
        teamId: teamId,
        memberUid: memberUid,
      );
      if (!onTeam) {
        await _remoteDatabaseService.upsertWorkspaceMember(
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
            teamIds: [teamId],
            teamRoles: {teamId: role},
          ),
          teamId: teamId,
          teamRole: role,
        );
      }
      await _remoteDatabaseService.addMemberIdToTeam(
        workspaceId: workspaceId,
        teamId: teamId,
        memberGithubId: memberUid,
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
      await _reconcileOnce(workspaceId);
      final stream = await _remoteDatabaseService.getMembers(workspaceId);
      return right(stream);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }
}

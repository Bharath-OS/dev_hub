import 'package:dev_hub/core/constants/repo_roles.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/membership/data/data%20source/remote/membership_firestore_datasource.dart';
import 'package:dev_hub/features/membership/data/model/member_model.dart';
import 'package:dev_hub/features/teams_management/data/datasource/teams_remote_data_source_impl.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/teams_management/domain/repository/teams_repository_interface.dart';
import 'package:dev_hub/features/teams_management/params/team_params.dart';
import 'package:dev_hub/features/workspace/data/Datasource/workspace_datasource.dart';
import 'package:dev_hub/shared/data/datasources/media_storage_data_source.dart';
import 'package:fpdart/fpdart.dart';

class TeamsRepositoryImpl implements TeamsRepositoryInterface {
  final TeamsRemoteDataSource _remoteDataSource;
  final WorkspaceDataSource _workspaceDataSource;
  final MembershipFirestoreDatasource _membershipFirestore;
  final MediaStorageDataSource _storageDataSource;

  TeamsRepositoryImpl({
    required this._remoteDataSource,
    required this._workspaceDataSource,
    required this._membershipFirestore,
    required this._storageDataSource,
  });

  @override
  Future<Either<Failure, TeamEntity>> createTeam(TeamParams teamParams) async {
    try {
      final name = teamParams.name?.trim() ?? '';
      final workspaceId = teamParams.workspaceId?.trim() ?? '';
      final repoFullName = teamParams.githubRepoFullName?.trim() ?? '';
      if (name.isEmpty) {
        return left(Failure('Enter a team name.'));
      }
      if (workspaceId.isEmpty) {
        return left(Failure('This team is missing a workspace.'));
      }
      if (repoFullName.isEmpty || !repoFullName.contains('/')) {
        return left(Failure('Choose a repository for this team.'));
      }

      final existing = await _remoteDataSource.listTeams(workspaceId);
      final duplicate = existing.any(
        (team) => team.name.trim().toLowerCase() == name.toLowerCase(),
      );
      if (duplicate) {
        return left(
          Failure('A team named $name already exists in this workspace.'),
        );
      }

      String? uploadedAvatarUrl;
      final avatarFile = teamParams.avatarFile;
      if (avatarFile != null) {
        uploadedAvatarUrl = await _storageDataSource.saveImage(avatarFile);
      }

      final usedIds = existing.map((team) => team.id).toSet();
      var teamId = DateTime.now().microsecondsSinceEpoch;
      while (usedIds.contains(teamId)) {
        teamId += 1;
      }
      final now = DateTime.now();
      final slug = name
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
          .replaceAll(RegExp(r'^-+|-+$'), '');
      final team = TeamModel(
        id: teamId,
        workspaceId: workspaceId,
        orgName: teamParams.orgName?.trim() ?? '',
        name: name,
        description: teamParams.description?.trim() ?? '',
        avatarUrl: uploadedAvatarUrl ?? teamParams.avatarUrl ?? '',
        githubTeamSlug: slug.isEmpty ? 'team-$teamId' : slug,
        githubRepoName: repoFullName.split('/').last,
        githubRepoFullName: repoFullName,
        githubRepoId: teamParams.githubRepoId,
        createdAt: now,
        updatedAt: now,
        membersIds: const [],
        teamLeadIds: const [],
        privacy: teamParams.privacy?.name ?? 'secret',
        permission: teamParams.permission?.name ?? 'push',
        memberCount: 0,
        repoCount: 1,
      );
      final savedTeam = await _remoteDataSource.createTeam(team);
      await _workspaceDataSource.updateTeamCount(
        workspaceId: workspaceId,
        increment: 1,
      );
      await _seedCreatorAsTeamMember(savedTeam, teamParams);
      final creatorId = teamParams.creatorGithubId?.trim() ?? '';
      final seeded = creatorId.isNotEmpty;
      return right(
        savedTeam.copyWith(
          memberCount: seeded ? 1 : 0,
          membersIds: seeded ? [creatorId] : const [],
          teamLeadIds: seeded ? [creatorId] : const [],
        ),
      );
    } catch (e) {
      return left(Failure(_plainError(e)));
    }
  }

  String _plainError(Object error) {
    final text = error.toString();
    if (text.startsWith('Exception: ')) {
      return text.substring('Exception: '.length);
    }
    return text;
  }

  Future<void> _seedCreatorAsTeamMember(
    TeamEntity team,
    TeamParams params,
  ) async {
    final username = params.creatorUsername?.trim() ?? '';
    final githubId = params.creatorGithubId?.trim() ?? '';
    if (username.isEmpty || githubId.isEmpty || params.workspaceId == null) {
      return;
    }
    final teamId = team.id.toString();
    final roleLabel = RepoRoles.teamLead.label;
    await _membershipFirestore.upsertWorkspaceMember(
      member: MemberModel(
        uid: githubId,
        memberName: (params.creatorDisplayName?.isNotEmpty ?? false)
            ? params.creatorDisplayName!
            : username,
        memberEmail: params.creatorEmail ?? '',
        memberAvatarUrl: params.creatorAvatarUrl ?? '',
        role: roleLabel,
        joinedAt: DateTime.now(),
        githubUsername: username,
        workspaceId: params.workspaceId!,
        invitedBy: null,
        teamIds: [teamId],
        teamRoles: {teamId: roleLabel},
      ),
      teamId: teamId,
      teamRole: roleLabel,
    );
    await _membershipFirestore.addMemberIdToTeam(
      workspaceId: params.workspaceId!,
      teamId: teamId,
      memberGithubId: githubId,
      isTeamLead: true,
    );
  }

  @override
  Future<Either<Failure, Stream<List<TeamEntity>>>> getTeams({
    required String workspaceId,
    required String memberGithubId,
    String? memberUsername,
  }) async {
    try {
      final result = await _remoteDataSource.getTeams(
        workspaceId,
        memberGithubId: memberGithubId,
        memberUsername: memberUsername,
      );
      return right(result);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> deleteTeam(TeamParams teamParams) async {
    try {
      final workspaceId = teamParams.workspaceId?.trim() ?? '';
      final teamId = teamParams.id;
      if (workspaceId.isEmpty || teamId == null) {
        return left(
          Failure('This team cannot be deleted because it is missing an id.'),
        );
      }
      await _remoteDataSource.deleteTeam(
        workspaceId: workspaceId,
        teamId: teamId,
      );
      await _membershipFirestore.syncWorkspaceTeamLeadIds(
        workspaceId: workspaceId,
      );
      await _workspaceDataSource.updateTeamCount(
        workspaceId: teamParams.workspaceId!,
        increment: -1,
      );
      return right("Team deleted successfully");
    } catch (e) {
      return left(Failure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateTeam({required TeamParams params}) async {
    try {
      final original = params.originalTeamEntity;
      if (original == null) {
        return left(
          Failure('This team cannot be updated because it is missing.'),
        );
      }
      final firestoreDataMap = getGitHubUpdatedDataMap(original, params);

      final avatarFile = params.avatarFile;
      if (avatarFile != null) {
        final avatarUrl = await _storageDataSource.saveImage(avatarFile);
        firestoreDataMap['avatar url'] = avatarUrl;
      }

      if (firestoreDataMap.isEmpty) {
        return left(Failure("No changes detected."));
      }

      await _remoteDataSource.updateTeam(
        workspaceId: original.workspaceId,
        teamId: original.id,
        data: firestoreDataMap,
      );
      return right(null);
    } catch (e) {
      return left(Failure(e.toString()));
    }
  }

  /// Fields safe to send to GitHub's team PATCH API.
  Map<String, dynamic> getGitHubUpdatedDataMap(
    TeamEntity originalTeamEntity,
    TeamParams teamUpdates,
  ) {
    return {
      if (teamUpdates.name != null &&
          originalTeamEntity.name != teamUpdates.name)
        "name": teamUpdates.name,
      if (teamUpdates.description != null &&
          originalTeamEntity.description != teamUpdates.description)
        "description": teamUpdates.description,
      if (teamUpdates.privacy != null &&
          originalTeamEntity.privacy != teamUpdates.privacy!.name)
        "privacy": teamUpdates.privacy!.name,
      if (teamUpdates.permission != null &&
          originalTeamEntity.permission != teamUpdates.permission!.name)
        "permission": teamUpdates.permission!.name,
    };
  }
}

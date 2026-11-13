import 'package:dev_hub/core/constants/repo_roles.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/utils/api_response_validator.dart';
import 'package:dev_hub/features/membership/data/data%20source/remote/membership_firestore_datasource.dart';
import 'package:dev_hub/features/membership/data/model/member_model.dart';
import 'package:dev_hub/features/teams_management/data/datasource/teams_github_datasource.dart';
import 'package:dev_hub/features/teams_management/data/datasource/teams_remote_data_source_impl.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/teams_management/domain/repository/teams_repository_interface.dart';
import 'package:dev_hub/features/teams_management/params/team_params.dart';
import 'package:dev_hub/features/workspace/data/Datasource/workspace_datasource.dart';
import 'package:fpdart/fpdart.dart';

class TeamsRepositoryImpl implements TeamsRepositoryInterface {
  final TeamsGitHubDataSource _gitHubDataSource;
  final TeamsRemoteDataSource _remoteDataSource;
  final WorkspaceDataSource _workspaceDataSource;
  final MembershipFirestoreDatasource _membershipFirestore;

  TeamsRepositoryImpl({
    required this._gitHubDataSource,
    required this._remoteDataSource,
    required this._workspaceDataSource,
    required this._membershipFirestore,
  });

  @override
  Future<Either<Failure, TeamEntity>> createTeam(TeamParams teamParams) async {
    try {
      final result = await _gitHubDataSource.createGitHubTeam(
        orgName: teamParams.orgName!,
        teamParams: teamParams,
      );
      final response = ApiResponseValidator.validate(result);
      return await response.fold((failure) async => left(failure), (
        apiResponse,
      ) async {
        final teamModel = TeamModel.fromMap(apiResponse.data);
        // Start with empty membership; seed creator below so count stays accurate.
        final teamWithWorkspace = teamModel.copyWith(
          workspaceId: teamParams.workspaceId,
          githubRepoFullName: teamParams.githubRepoFullName,
          githubRepoName: teamParams.githubRepoFullName!.split('/').last,
          memberCount: 0,
          membersIds: const [],
          teamLeadIds: const [],
        );
        final savedTeam = await _remoteDataSource.createTeam(teamWithWorkspace);
        await _workspaceDataSource.updateTeamCount(
          workspaceId: teamParams.workspaceId!,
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
      });
    } catch (e) {
      return left(Failure(e.toString()));
    }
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
      await _gitHubDataSource.deleteTeam(
        orgName: teamParams.orgName!,
        teamSlug: teamParams.githubTeamSlug!,
      );
      await _remoteDataSource.deleteTeam(
        workspaceId: teamParams.workspaceId!,
        teamId: teamParams.id!,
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
      final dataMap = getUpdatedDataMap(params.originalTeamEntity!, params);
      if (dataMap.isEmpty) {
        return left(Failure("No changes detected."));
      }
      final result = await _gitHubDataSource.modifyTeamDetails(
        orgName: params.orgName!,
        teamSlug: params.githubTeamSlug!,
        data: dataMap,
      );
      final response = ApiResponseValidator.validate(result);
      return await response.fold((failure) => left(failure), (
        gitHubResponse,
      ) async {
        if (gitHubResponse.data['slug'] != null) {
          dataMap['team slug'] = gitHubResponse.data['slug'];
        }
        await _remoteDataSource.updateTeam(
          workspaceId: params.originalTeamEntity!.workspaceId,
          teamId: params.originalTeamEntity!.id,
          data: dataMap,
        );
        return right(null);
      });
    } catch (e) {
      return left(Failure(e.toString()));
    }
  }

  Map<String, dynamic> getUpdatedDataMap(
    TeamEntity originalTeamEntity,
    TeamParams teamUpdates,
  ) {
    //In future, decided to add more fields for editing.
    Map<String, dynamic> map = {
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
    return map;
  }
}

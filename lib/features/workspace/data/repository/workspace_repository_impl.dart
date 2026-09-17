import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/teams_management/data/datasource/teams_github_datasource.dart';
import 'package:dev_hub/features/teams_management/data/datasource/teams_remote_data_source_impl.dart';
import 'package:dev_hub/features/workspace/data/Datasource/github_workspace_datasource.dart';
import 'package:dev_hub/features/workspace/domain/entity/github_repository_entity.dart';
import 'package:dev_hub/shared/data/datasources/local/token_manager.dart';
import 'package:dev_hub/shared/data/datasources/media_storage_data_source.dart';
import 'package:flutter/cupertino.dart';
import 'package:fpdart/fpdart.dart';
import '../../../teams_management/data/model/team_model.dart';
import '../../domain/entity/workspace_entity.dart';
import '../../domain/repository/workspace_repo.dart';
import '../Datasource/workspace_datasource.dart';

class WorkspaceRepositoryImpl implements WorkspaceRepository {
  final WorkspaceDataSource _dataSource;
  final TeamsRemoteDataSource _teamsRemoteDataSource;
  final GithubWorkspaceDataSource _githubApiService;
  final TeamsGitHubDataSource _teamsGitHubDataSource;
  final MediaStorageDataSource _storageDataSource;
  final TokenManager _tokenManager;

  WorkspaceRepositoryImpl({
    required this._dataSource,
    required this._githubApiService,
    required this._storageDataSource,
    required this._tokenManager,
    required this._teamsGitHubDataSource,
    required this._teamsRemoteDataSource,
  });

  @override
  Future<Either<Failure, WorkspaceEntity>> createWorkspace(
    WorkspaceParams params,
  ) async {
    try {
      var avatarUrl = params.avatarUrl;
      final avatarFile = params.avatarFile;
      if (avatarFile != null) {
        avatarUrl = await _storageDataSource.saveImage(avatarFile);
      }
      final result = await _dataSource.createWorkspace(
        params,
        avatarUrl: avatarUrl,
      );
      return right(result);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, WorkspaceEntity>> updateWorkspace(
    WorkspaceParams updatedWorkspace,
  ) async {
    try {
      final updatedWorkspaceModel = await _dataSource.updateWorkspace(
        updatedWorkspace,
      );
      return right(updatedWorkspaceModel);
    } catch (e) {
      return left(Failure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<GitHubRepositoryEntity>>> getRepositories(
    String orgName,
  ) async {
    final accessToken = await _tokenManager.getToken();
    if (accessToken == null) {
      return left(Failure("Couldn't find user access token"));
    }
    try {
      final repositoryList = await _githubApiService.getRepositories(
        orgName: orgName,
        accessToken: accessToken,
      );
      for (var repo in repositoryList) {
        debugPrint(
          "Here is the repo name: ${repo.name} and full name: ${repo.fullName} and ${repo.htmlUrl}",
        );
      }
      return right(repositoryList);
    } catch (error) {
      if (error is Failure) {
        return left(error);
      }
      return left(Failure(error.toString()));
    }
  }

  @override
  Stream<List<WorkspaceEntity>> getWorkspaces(String userId) {
    try {
      return _dataSource.getWorkspaceStream(userId);
    } catch (error) {
      throw (Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> deleteWorkspace(
    WorkspaceEntity workspace,
  ) async {
    try {
      final failedUsers = <String>[];
      final teamStream = await _teamsRemoteDataSource.getTeams(workspace.id);
      final teamsList = await teamStream.first;
      for (final team in teamsList) {
        await _teamsGitHubDataSource.deleteTeam(
          orgName: workspace.githubOrgLogin,
          teamSlug: team.githubTeamSlug,
        );
        await _teamsRemoteDataSource.deleteTeam(
          workspaceId: workspace.id,
          teamId: team.id,
        );
      }
      final repoCollaborators = await _githubApiService.getRepoCollaborators(
        workspace.repositoryName,
      );
      if (repoCollaborators.isEmpty) {
        await _dataSource.deleteWorkspace(workspace.id);
        return right(true);
      }
      for (UserEntity collaborator in repoCollaborators) {
        try {
          await _githubApiService.revokeRepoAccess(
            workspace.repositoryName,
            collaborator.githubUsername,
          );
        } catch (e) {
          debugPrint('Failed to remove ${collaborator.githubUsername}: $e');
          failedUsers.add(collaborator.githubUsername);
        }
      }
      if (workspace.avatarUrl != null && workspace.avatarUrl!.isNotEmpty) {
        await _storageDataSource.removeImage(
          workspace.avatarUrl!.split('/').last,
        );
      }
      if (failedUsers.isEmpty) {
        await _dataSource.deleteWorkspace(workspace.id);
        return right(true);
      } else {
        return left(
          Failure(
            "Workspace could not be deleted because the app failed to remove these GitHub collaborators: ${failedUsers.join(', ')}",
          ),
        );
      }
    } catch (e) {
      return left(Failure(e.toString()));
    }
  }
}

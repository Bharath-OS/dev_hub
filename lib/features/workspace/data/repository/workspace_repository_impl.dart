import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/constants/repo_roles.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/membership/data/model/member_model.dart';
import 'package:dev_hub/features/membership/data/data%20source/remote/membership_firestore_datasource.dart';
import 'package:dev_hub/features/membership/data/data%20source/remote/membership_github_datasource_impl.dart';
import 'package:dev_hub/features/teams_management/data/datasource/teams_remote_data_source_impl.dart';
import 'package:dev_hub/features/workspace/data/Datasource/github_workspace_datasource.dart';
import 'package:dev_hub/features/workspace/domain/entity/github_repository_entity.dart';
import 'package:dev_hub/shared/data/datasources/local/token_manager.dart';
import 'package:dev_hub/shared/data/datasources/media_storage_data_source.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:fpdart/fpdart.dart';
import '../../domain/entity/workspace_entity.dart';
import '../../domain/repository/workspace_repo.dart';
import '../Datasource/workspace_datasource.dart';

class WorkspaceRepositoryImpl implements WorkspaceRepository {
  final WorkspaceDataSource _dataSource;
  final TeamsRemoteDataSource _teamsRemoteDataSource;
  final GithubWorkspaceDataSource _githubApiService;
  final MediaStorageDataSource _storageDataSource;
  final TokenManager _tokenManager;
  final MembershipFirestoreDatasource _membershipDatabaseService;
  final MembershipGithubDatasource _membershipGitHubService;

  WorkspaceRepositoryImpl({
    required this._dataSource,
    required this._githubApiService,
    required this._storageDataSource,
    required this._tokenManager,
    required this._teamsRemoteDataSource,
    required this._membershipDatabaseService,
    required this._membershipGitHubService,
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
      await _syncRepoCollaborators(result);
      return right(result);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  /// Fetches the attached repository's collaborators and creates a Firestore
  /// member document for each one that has a known role. Members with no
  /// effective permission, unmapped permissions (`push`/`triage`), duplicate
  /// documents, and the creator themselves are skipped. Individual failures
  /// are logged and do not abort the remaining collaborators.
  Future<void> _syncRepoCollaborators(WorkspaceEntity workspace) async {
    try {
      final collaborators = await _githubApiService.getRepoCollaborators(
        workspace.repositoryName,
      );
      final creator = await _githubApiService.getAuthenticatedUser();
      for (final collaborator in collaborators) {
        try {
          if (creator != null && collaborator.githubId == creator.githubId) {
            continue;
          }
          final permission = await _membershipGitHubService
              .getUserRepoPermission(
                orgNameWithRepoName: workspace.repositoryName,
                username: collaborator.githubUsername,
              );
          if (permission.isEmpty) {
            continue;
          }
          final roleLabel = _mapPermissionToRoleLabel(permission);
          if (roleLabel == null) {
            debugPrint(
              'Skipping @${collaborator.githubUsername}: '
              'unmapped repo permission "$permission"',
            );
            continue;
          }
          final existing = await _membershipDatabaseService
              .findMemberByUsername(
                workspaceId: workspace.id,
                username: collaborator.githubUsername,
              );
          if (existing != null) {
            continue;
          }
          await _membershipDatabaseService.upsertWorkspaceMember(
            member: MemberModel(
              uid: '${collaborator.githubId}',
              workspaceId: workspace.id,
              memberName: collaborator.displayName.isEmpty
                  ? collaborator.githubUsername
                  : collaborator.displayName,
              memberEmail: collaborator.email,
              memberAvatarUrl: collaborator.avatarUrl ?? '',
              role: roleLabel,
              joinedAt: DateTime.now(),
              githubUsername: collaborator.githubUsername,
              invitedBy: workspace.adminId,
            ),
          );
        } catch (error) {
          debugPrint(
            'Failed to sync collaborator @${collaborator.githubUsername}: $error',
          );
        }
      }
    } catch (error) {
      debugPrint('Failed to sync repository collaborators: $error');
    }
  }

  /// Maps a normalized GitHub permission to a workspace role label. Only
  /// `pull`, `maintain` and `admin` are mapped for now; `push` and `triage`
  /// return null so the sync skips them.
  String? _mapPermissionToRoleLabel(String permission) {
    switch (permission) {
      case 'pull':
        return RepoRoles.developer.label;
      case 'maintain':
        return RepoRoles.teamLead.label;
      case 'admin':
        return RepoRoles.workspaceAdmin.label;
      default:
        return null;
    }
  }

  @override
  Future<Either<Failure, void>> updateWorkspace(
    WorkspaceParams updatedWorkspace,
  ) async {
    try {
      var avatarUrl = updatedWorkspace.avatarUrl;
      final avatarFile = updatedWorkspace.avatarFile;
      if (avatarFile != null) {
        avatarUrl = await _storageDataSource.saveImage(avatarFile);
      }
      await _dataSource.updateWorkspace(
        WorkspaceParams(
          id: updatedWorkspace.id,
          name: updatedWorkspace.name,
          description: updatedWorkspace.description,
          avatarUrl: avatarUrl,
          repositoryName: updatedWorkspace.repositoryName,
          announcementPosting: updatedWorkspace.announcementPosting,
          updatedAt: updatedWorkspace.updatedAt,
        ),
      );
      return right(null);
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
  Stream<List<WorkspaceEntity>> getWorkspaces(String userGithubId) {
    try {
      return _dataSource.getWorkspaceStream(userGithubId);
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
        await _teamsRemoteDataSource.deleteTeam(
          workspaceId: workspace.id,
          teamId: team.id,
        );
      }
      var repoCollaborators = <UserEntity>[];
      try {
        repoCollaborators = List<UserEntity>.from(
          await _githubApiService.getRepoCollaborators(
            workspace.repositoryName,
          ),
        );
      } catch (error) {
        debugPrint(
          'Skipping GitHub collaborator cleanup because login no longer has repository access: $error',
        );
      }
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

  @override
  Future<Either<Failure, void>> leaveFromTheWorkspace({
    required String userId,
    required String workspaceId,
    required String repositoryName,
    required String githubUsername,
  }) async {
    try {
      // 1) Remove from every team + Members collection + workspace memberUids.
      await _membershipDatabaseService.removeMemberFromWorkspace(
        workspaceId: workspaceId,
        memberUid: userId,
        username: githubUsername,
      );

      // 2) Keep workspace array in sync even if no Members doc existed.
      await _dataSource.leaveFromWorkspace(
        userId: userId,
        workspaceId: workspaceId,
      );

      // 3) Revoke GitHub collaborator access on the linked repository.
      await _githubApiService.revokeRepoAccess(repositoryName, githubUsername);

      return right(null);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }
}

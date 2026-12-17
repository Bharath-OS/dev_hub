import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/github_app/data/datasource/github_app_firestore_datasource.dart';
import 'package:dev_hub/features/github_app/data/datasource/github_app_remote_datasource.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/domain/repository/github_app_repository.dart';
import 'package:fpdart/fpdart.dart';

class GitHubAppRepositoryImpl implements GitHubAppRepository {
  GitHubAppRepositoryImpl({
    required GitHubAppFirestoreDatasource firestore,
    required GitHubAppRemoteDatasource remote,
  })  : _firestore = firestore,
        _remote = remote;

  final GitHubAppFirestoreDatasource _firestore;
  final GitHubAppRemoteDatasource _remote;

  @override
  Stream<GitHubAppInstallationEntity> watchInstallation(String workspaceId) {
    return _firestore.watchInstallation(workspaceId);
  }

  @override
  Future<Either<Failure, String>> prepareInstallUrl(String workspaceId) async {
    final result = await _remote.prepareInstall(workspaceId);
    return result.map((value) => value.installUrl);
  }

  @override
  Future<Either<Failure, GitHubAppInstallationEntity>> refreshInstallation(
    String workspaceId,
  ) {
    return _remote.refreshInstallation(workspaceId);
  }

  @override
  Future<Either<Failure, int>> syncTeam({
    required String workspaceId,
    required String teamId,
  }) {
    return _remote.syncTeam(workspaceId: workspaceId, teamId: teamId);
  }
}
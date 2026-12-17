import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/usecases/usecase.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/domain/repository/github_app_repository.dart';
import 'package:fpdart/fpdart.dart';

class WatchGitHubAppInstallationUseCase {
  final GitHubAppRepository _repository;

  WatchGitHubAppInstallationUseCase(this._repository);

  Stream<GitHubAppInstallationEntity> call(String workspaceId) {
    return _repository.watchInstallation(workspaceId);
  }
}

class PrepareGitHubAppInstallUseCase
    implements UseCase<String, String> {
  final GitHubAppRepository _repository;

  PrepareGitHubAppInstallUseCase(this._repository);

  @override
  Future<Either<Failure, String>> call(String workspaceId) {
    return _repository.prepareInstallUrl(workspaceId);
  }
}

class RefreshGitHubAppInstallationUseCase
    implements UseCase<GitHubAppInstallationEntity, String> {
  final GitHubAppRepository _repository;

  RefreshGitHubAppInstallationUseCase(this._repository);

  @override
  Future<Either<Failure, GitHubAppInstallationEntity>> call(String workspaceId) {
    return _repository.refreshInstallation(workspaceId);
  }
}

class SyncTeamGitHubUseCase implements UseCase<int, SyncTeamGitHubParams> {
  final GitHubAppRepository _repository;

  SyncTeamGitHubUseCase(this._repository);

  @override
  Future<Either<Failure, int>> call(SyncTeamGitHubParams params) {
    return _repository.syncTeam(
      workspaceId: params.workspaceId,
      teamId: params.teamId,
    );
  }
}

class SyncTeamGitHubParams {
  final String workspaceId;
  final String teamId;

  const SyncTeamGitHubParams({
    required this.workspaceId,
    required this.teamId,
  });
}
import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:fpdart/fpdart.dart';

abstract interface class GitHubAppRepository {
  Stream<GitHubAppInstallationEntity> watchInstallation(String workspaceId);

  Future<Either<Failure, String>> prepareInstallUrl(String workspaceId);

  Future<Either<Failure, GitHubAppInstallationEntity>> refreshInstallation(
    String workspaceId,
  );

  Future<Either<Failure, int>> syncTeam({
    required String workspaceId,
    required String teamId,
  });
}

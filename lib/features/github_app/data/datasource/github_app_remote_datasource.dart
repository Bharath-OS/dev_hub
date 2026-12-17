import 'package:cloud_functions/cloud_functions.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/github_app/data/model/github_app_installation_model.dart';
import 'package:fpdart/fpdart.dart';

abstract interface class GitHubAppRemoteDatasource {
  Future<Either<Failure, ({String installUrl, String state})>> prepareInstall(
    String workspaceId,
  );

  Future<Either<Failure, GitHubAppInstallationModel>> refreshInstallation(
    String workspaceId,
  );

  Future<Either<Failure, int>> syncTeam({
    required String workspaceId,
    required String teamId,
  });
}

class GitHubAppRemoteDatasourceImpl implements GitHubAppRemoteDatasource {
  final FirebaseFunctions _functions;

  GitHubAppRemoteDatasourceImpl({FirebaseFunctions? functions})
      : _functions = functions ?? FirebaseFunctions.instance;

  @override
  Future<Either<Failure, ({String installUrl, String state})>> prepareInstall(
    String workspaceId,
  ) async {
    try {
      final callable = _functions.httpsCallable('prepare_github_app_install');
      final result = await callable.call<Map<String, dynamic>>({
        'workspaceId': workspaceId,
      });
      final data = Map<String, dynamic>.from(result.data as Map);
      final url = '${data['installUrl'] ?? ''}';
      final state = '${data['state'] ?? ''}';
      if (url.isEmpty) {
        return left(Failure('Could not start GitHub App installation.'));
      }
      return right((installUrl: url, state: state));
    } on FirebaseFunctionsException catch (e) {
      return left(Failure(e.message ?? 'GitHub App install failed.'));
    } catch (e) {
      return left(Failure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, GitHubAppInstallationModel>> refreshInstallation(
    String workspaceId,
  ) async {
    try {
      final callable = _functions.httpsCallable('refresh_github_app_installation');
      final result = await callable.call<Map<String, dynamic>>({
        'workspaceId': workspaceId,
      });
      final data = Map<String, dynamic>.from(result.data as Map);
      final installation = data['installation'];
      if (installation is Map) {
        return right(
          GitHubAppInstallationModel.fromMap(
            Map<String, dynamic>.from(installation),
          ),
        );
      }
      return right(const GitHubAppInstallationModel());
    } on FirebaseFunctionsException catch (e) {
      return left(Failure(e.message ?? 'Could not refresh GitHub App status.'));
    } catch (e) {
      return left(Failure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, int>> syncTeam({
    required String workspaceId,
    required String teamId,
  }) async {
    try {
      final callable = _functions.httpsCallable('sync_team_github');
      final result = await callable.call<Map<String, dynamic>>({
        'workspaceId': workspaceId,
        'teamId': teamId,
      });
      final data = Map<String, dynamic>.from(result.data as Map);
      final updated = data['updated'];
      if (updated is int) return right(updated);
      if (updated is num) return right(updated.toInt());
      return right(0);
    } on FirebaseFunctionsException catch (e) {
      return left(Failure(e.message ?? 'Sync failed.'));
    } catch (e) {
      return left(Failure(e.toString()));
    }
  }
}
import 'package:cloud_functions/cloud_functions.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/github_app/data/datasource/github_app_callable_errors.dart';
import 'package:dev_hub/features/github_app/data/model/github_app_installation_model.dart';
import 'package:fpdart/fpdart.dart';

typedef GitHubAppCallable =
    Future<Map<String, dynamic>> Function(
      String name,
      Map<String, dynamic> data,
    );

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
  final GitHubAppCallable _call;

  GitHubAppRemoteDatasourceImpl({
    FirebaseFunctions? functions,
    GitHubAppCallable? call,
  }) : _call = call ?? _firebaseCaller(functions ?? FirebaseFunctions.instance);

  static GitHubAppCallable _firebaseCaller(FirebaseFunctions functions) {
    return (name, data) async {
      final result = await functions.httpsCallable(name).call(data);
      final raw = result.data;
      if (raw is Map) {
        return Map<String, dynamic>.from(raw);
      }
      return <String, dynamic>{};
    };
  }

  @override
  Future<Either<Failure, ({String installUrl, String state})>> prepareInstall(
    String workspaceId,
  ) async {
    try {
      final data = await _call('prepare_github_app_install', {
        'workspaceId': workspaceId,
      });
      final url = '${data['installUrl'] ?? ''}';
      final state = '${data['state'] ?? ''}';
      if (url.isEmpty) {
        return left(Failure('Could not start GitHub App installation.'));
      }
      return right((installUrl: url, state: state));
    } on FirebaseFunctionsException catch (e) {
      return left(Failure(mapGitHubAppCallableError(e)));
    } catch (_) {
      return left(
        Failure('Could not start GitHub App installation. Try again.'),
      );
    }
  }

  @override
  Future<Either<Failure, GitHubAppInstallationModel>> refreshInstallation(
    String workspaceId,
  ) async {
    try {
      final data = await _call('refresh_github_app_installation', {
        'workspaceId': workspaceId,
      });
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
      return left(Failure(mapGitHubAppCallableError(e)));
    } catch (_) {
      return left(Failure('Could not refresh GitHub App status. Try again.'));
    }
  }

  @override
  Future<Either<Failure, int>> syncTeam({
    required String workspaceId,
    required String teamId,
  }) async {
    try {
      final data = await _call('sync_team_github', {
        'workspaceId': workspaceId,
        'teamId': teamId,
      });
      final updated = data['updated'];
      if (updated is int) return right(updated);
      if (updated is num) return right(updated.toInt());
      return right(0);
    } on FirebaseFunctionsException catch (e) {
      return left(Failure(mapGitHubAppCallableError(e)));
    } catch (_) {
      return left(Failure('Could not sync this team with GitHub. Try again.'));
    }
  }
}

import 'package:cloud_functions/cloud_functions.dart';
import 'package:dev_hub/core/errors/failures.dart';

abstract interface class RepoCollaboratorDatasource {
  Future<void> grant({
    required String workspaceId,
    required String owner,
    required String repo,
    required String username,
    required String permission,
  });
}

class RepoCollaboratorDatasourceImpl implements RepoCollaboratorDatasource {
  final FirebaseFunctions _functions;

  RepoCollaboratorDatasourceImpl({FirebaseFunctions? functions})
    : _functions = functions ?? FirebaseFunctions.instance;

  @override
  Future<void> grant({
    required String workspaceId,
    required String owner,
    required String repo,
    required String username,
    required String permission,
  }) async {
    try {
      final callable = _functions.httpsCallable('add_repo_collaborator');
      await callable.call<Map<String, dynamic>>({
        'workspaceId': workspaceId,
        'owner': owner,
        'repo': repo,
        'username': username,
        'permission': permission,
      });
    } on FirebaseFunctionsException catch (e) {
      throw Failure(
        e.message ??
            'Could not grant GitHub repository access. Connect the GitHub App and try again.',
      );
    }
  }
}

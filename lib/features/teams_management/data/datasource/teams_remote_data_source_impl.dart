import 'package:dev_hub/core/params/firestore_params.dart';
import 'package:dev_hub/core/utils/firestore_time.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/shared/data/datasources/remote/firestore_service.dart';

abstract interface class TeamsRemoteDataSource {
  Future<TeamModel> createTeam(TeamModel team);

  Future<List<TeamModel>> listTeams(String workspaceId);

  Future<void> deleteTeam({required String workspaceId, required int teamId});

  /// [memberGithubId] is the stable GitHub numeric id (string).
  /// [memberUsername] is optional legacy fallback while old team docs still
  /// store usernames in `member ids`.
  Future<Stream<List<TeamEntity>>> getTeams(
    String workspaceId, {
    String? memberGithubId,
    String? memberUsername,
  });

  Future<void> updateTeam({
    required String workspaceId,
    required int teamId,
    required Map<String, dynamic> data,
  });
}

class TeamsRemoteDataSourceImpl implements TeamsRemoteDataSource {
  final FirestoreService _remoteDatabaseService;
  final String _teamCollectionName = 'Teams';
  TeamsRemoteDataSourceImpl(this._remoteDatabaseService);

  @override
  Future<TeamModel> createTeam(TeamModel team) async {
    try {
      await _remoteDatabaseService.create(
        FirestoreParams(
          collectionPath: "Workspaces/${team.workspaceId}/Teams",
          id: team.id.toString(),
          data: team.toMap(),
        ),
      );
      return team;
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  @override
  Future<List<TeamModel>> listTeams(String workspaceId) async {
    final snapshot = await _remoteDatabaseService
        .readAll(
          FirestoreParams(
            collectionPath: 'Workspaces/$workspaceId/$_teamCollectionName',
            orderByField: null,
          ),
        )
        .first;
    return snapshot.docs.map((doc) => TeamModel.fromMap(doc.data())).toList();
  }

  @override
  Future<Stream<List<TeamEntity>>> getTeams(
    String workspaceId, {
    String? memberGithubId,
    String? memberUsername,
  }) async {
    final githubId = memberGithubId?.trim() ?? '';
    final username = memberUsername?.trim().toLowerCase() ?? '';

    // Listen to all teams in the workspace, then keep only teams that include
    // this user. Server `array-contains` alone cannot match both new GitHub-id
    // entries and legacy username entries in one query.
    return _remoteDatabaseService
        .readAll(
          FirestoreParams(
            collectionPath: 'Workspaces/$workspaceId/$_teamCollectionName',
            orderByField: null,
          ),
        )
        .map((snapshot) {
          var teams = snapshot.docs
              .map((doc) => TeamModel.fromMap(doc.data()))
              .toList();

          if (githubId.isNotEmpty || username.isNotEmpty) {
            teams = teams.where((team) {
              final ids = team.membersIds.map((e) => e.toLowerCase()).toSet();
              if (githubId.isNotEmpty && ids.contains(githubId.toLowerCase())) {
                return true;
              }
              if (username.isNotEmpty && ids.contains(username)) {
                return true;
              }
              return false;
            }).toList();
          }

          teams.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return teams;
        });
  }

  @override
  Future<void> deleteTeam({
    required String workspaceId,
    required int teamId,
  }) async {
    final teamPath =
        'Workspaces/$workspaceId/$_teamCollectionName/${teamId.toString()}';

    // Cascade nested data before removing the team document.
    await _remoteDatabaseService.deleteCollectionDeep(
      collectionPath: '$teamPath/Tasks',
      nestedSubcollections: const ['Activities'],
    );
    await _remoteDatabaseService.deleteCollection('$teamPath/Messages');
    await _remoteDatabaseService.deleteCollection('$teamPath/Members');

    await _remoteDatabaseService.delete(
      FirestoreParams(
        collectionPath: 'Workspaces/$workspaceId/$_teamCollectionName',
        id: teamId.toString(),
      ),
    );
  }

  @override
  Future<void> updateTeam({
    required String workspaceId,
    required int teamId,
    required Map<String, dynamic> data,
  }) async {
    await _remoteDatabaseService.update(
      FirestoreParams(
        collectionPath: 'Workspaces/$workspaceId/$_teamCollectionName',
        id: teamId.toString(),
        data: {
          ...data,
          'updated at': firestoreServerTime(),
        },
      ),
    );
  }
}

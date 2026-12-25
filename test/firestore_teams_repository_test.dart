import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/membership/data/data%20source/remote/membership_firestore_datasource.dart';
import 'package:dev_hub/features/membership/data/model/member_model.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/teams_management/data/datasource/teams_github_datasource.dart';
import 'package:dev_hub/features/teams_management/data/datasource/teams_remote_data_source_impl.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:dev_hub/features/teams_management/data/repository/teams_repository_impl.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/teams_management/params/team_params.dart';
import 'package:dev_hub/features/workspace/data/Datasource/workspace_datasource.dart';
import 'package:dev_hub/shared/data/datasources/media_storage_data_source.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';

class _RecordingGitHub implements TeamsGitHubDataSource {
  int createCalls = 0;
  int deleteCalls = 0;
  int updateCalls = 0;

  @override
  Future<Response<dynamic>> createGitHubTeam({
    required String orgName,
    required TeamParams teamParams,
  }) async {
    createCalls++;
    throw Exception('GitHub team create should not run');
  }

  @override
  Future<void> deleteTeam({
    required String orgName,
    required String teamSlug,
  }) async {
    deleteCalls++;
    throw Exception('GitHub team delete should not run');
  }

  @override
  Future<Response<dynamic>> getATeamByName({
    required String orgName,
    required String teamSlug,
  }) async => throw UnimplementedError();

  @override
  Future<Response<dynamic>> getAllTeams({required String orgName}) async =>
      throw UnimplementedError();

  @override
  Future<Response<dynamic>> modifyTeamDetails({
    required String orgName,
    required String teamSlug,
    required Map<String, dynamic> data,
  }) async {
    updateCalls++;
    throw Exception('GitHub team update should not run');
  }
}

class _MemoryTeams implements TeamsRemoteDataSource {
  final Map<String, Map<String, TeamModel>> byWorkspace = {};
  bool failNextWrite = false;

  @override
  Future<TeamModel> createTeam(TeamModel team) async {
    if (failNextWrite) {
      failNextWrite = false;
      throw Exception('offline');
    }
    final bucket = byWorkspace.putIfAbsent(team.workspaceId, () => {});
    bucket[team.id.toString()] = team;
    return team;
  }

  Future<List<TeamModel>> listTeams(String workspaceId) async {
    return byWorkspace[workspaceId]?.values.toList() ?? const [];
  }

  @override
  Future<void> deleteTeam({
    required String workspaceId,
    required int teamId,
  }) async {
    byWorkspace[workspaceId]?.remove(teamId.toString());
  }

  @override
  Future<Stream<List<TeamEntity>>> getTeams(
    String workspaceId, {
    String? memberGithubId,
    String? memberUsername,
  }) async => Stream.value(byWorkspace[workspaceId]?.values.toList() ?? []);

  @override
  Future<void> updateTeam({
    required String workspaceId,
    required int teamId,
    required Map<String, dynamic> data,
  }) async {
    final current = byWorkspace[workspaceId]?[teamId.toString()];
    if (current == null) throw Exception('missing team');
    byWorkspace[workspaceId]![teamId.toString()] = current.copyWith(
      name: data['name'] as String?,
      description: data['description'] as String?,
    );
  }
}

class _MemoryWorkspace implements WorkspaceDataSource {
  final Map<String, int> counts = {};

  @override
  Future<void> updateTeamCount({
    required String workspaceId,
    required int increment,
  }) async {
    counts[workspaceId] = (counts[workspaceId] ?? 0) + increment;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MemoryMembers implements MembershipFirestoreDatasource {
  @override
  Future<MemberModel> upsertWorkspaceMember({
    required MemberModel member,
    String? teamId,
    String? teamRole,
  }) async => member;

  @override
  Future<void> addMemberIdToTeam({
    required String workspaceId,
    required String teamId,
    required String memberGithubId,
    required bool isTeamLead,
  }) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoStorage implements MediaStorageDataSource {
  @override
  Future<String> saveImage(XFile image) async => '';

  @override
  Future<Uint8List> downloadImage(String imagePath) async => Uint8List(0);

  @override
  Future<String> getImage() async => '';

  @override
  Future<void> removeImage(String imagePath) async {}
}

TeamParams _params({
  required String workspaceId,
  String name = 'Frontend',
  String? repo = 'acme/app',
}) {
  return TeamParams(
    workspaceId: workspaceId,
    orgName: 'acme',
    name: name,
    description: 'UI',
    githubRepoFullName: repo,
    githubRepoId: 9,
    creatorGithubId: '42',
    creatorUsername: 'lead',
    creatorDisplayName: 'Lead',
  );
}

void main() {
  late _RecordingGitHub github;
  late _MemoryTeams remote;
  late TeamsRepositoryImpl repo;

  setUp(() {
    github = _RecordingGitHub();
    remote = _MemoryTeams();
    repo = TeamsRepositoryImpl(
      gitHubDataSource: github,
      remoteDataSource: remote,
      workspaceDataSource: _MemoryWorkspace(),
      membershipFirestore: _MemoryMembers(),
      storageDataSource: _NoStorage(),
    );
  });

  test('createTeam stores the team without creating a GitHub team', () async {
    final result = await repo.createTeam(_params(workspaceId: 'ws-a'));
    expect(result.isRight(), isTrue);
    expect(github.createCalls, 0);
    final created = result.getOrElse((_) => throw StateError('missing'));
    expect(created.name, 'Frontend');
    expect(created.workspaceId, 'ws-a');
    expect(created.id, isNonZero);
  });

  test('two workspaces can both create a team named Frontend', () async {
    final first = await repo.createTeam(_params(workspaceId: 'ws-a'));
    final second = await repo.createTeam(_params(workspaceId: 'ws-b'));
    expect(first.isRight(), isTrue);
    expect(second.isRight(), isTrue);
    expect(github.createCalls, 0);
  });

  test('duplicate team name in the same workspace is rejected', () async {
    await repo.createTeam(_params(workspaceId: 'ws-a'));
    final again = await repo.createTeam(
      _params(workspaceId: 'ws-a', name: 'frontend'),
    );
    expect(again.isLeft(), isTrue);
    again.fold(
      (failure) => expect(failure.message.toLowerCase(), contains('already')),
      (_) => fail('expected duplicate failure'),
    );
  });

  test('missing team name or workspace returns a plain error', () async {
    final noName = await repo.createTeam(
      _params(workspaceId: 'ws-a', name: '  '),
    );
    final noWorkspace = await repo.createTeam(
      TeamParams(name: 'Frontend', githubRepoFullName: 'acme/app'),
    );
    expect(noName.isLeft(), isTrue);
    expect(noWorkspace.isLeft(), isTrue);
  });

  test('missing linked repository returns a plain error', () async {
    final result = await repo.createTeam(
      _params(workspaceId: 'ws-a', repo: null),
    );
    expect(result.isLeft(), isTrue);
    result.fold(
      (failure) =>
          expect(failure.message.toLowerCase(), contains('repository')),
      (_) => fail('expected repository failure'),
    );
  });

  test('firestore write failure is returned as a failure', () async {
    remote.failNextWrite = true;
    final result = await repo.createTeam(_params(workspaceId: 'ws-a'));
    expect(result, isA<Left<Failure, TeamEntity>>());
  });

  test('deleteTeam removes the Firestore team without GitHub', () async {
    final created = await repo.createTeam(_params(workspaceId: 'ws-a'));
    final team = created.getOrElse((_) => throw StateError('missing'));
    final deleted = await repo.deleteTeam(
      TeamParams(
        workspaceId: 'ws-a',
        id: team.id,
        githubTeamSlug: team.githubTeamSlug,
      ),
    );
    expect(deleted.isRight(), isTrue);
    expect(github.deleteCalls, 0);
    expect(remote.byWorkspace['ws-a'], isEmpty);
  });

  test('updateTeam changes Firestore fields without GitHub', () async {
    final created = await repo.createTeam(_params(workspaceId: 'ws-a'));
    final team = created.getOrElse((_) => throw StateError('missing'));
    final updated = await repo.updateTeam(
      params: TeamParams(
        name: 'Platform',
        description: 'Shared',
        originalTeamEntity: team,
        githubTeamSlug: team.githubTeamSlug,
        orgName: 'acme',
      ),
    );
    expect(updated.isRight(), isTrue);
    expect(github.updateCalls, 0);
    expect(remote.byWorkspace['ws-a']![team.id.toString()]!.name, 'Platform');
  });
}

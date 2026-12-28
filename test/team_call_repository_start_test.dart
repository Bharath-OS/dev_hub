import 'package:dev_hub/features/calls/data/datasource/start_team_call_datasource.dart';
import 'package:dev_hub/features/calls/data/datasource/team_call_firestore_datasource.dart';
import 'package:dev_hub/features/calls/data/models/team_call_model.dart';
import 'package:dev_hub/features/calls/data/repository/team_call_repository_impl.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/domain/failures/start_team_call_failure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

class _FakeStartDatasource implements StartTeamCallDatasource {
  @override
  Future<Either<StartTeamCallFailure, TeamCallEntity>> startCall({
    required String workspaceId,
    required String teamId,
    required CallMediaType mediaType,
    required TeamCallInviteMode inviteMode,
    String? teamDisplayName,
    List<String> calleeGithubIds = const [],
    String? calleeDisplayName,
  }) async {
    if (calleeGithubIds.contains('0')) {
      return Left(CalleeNotOnAppFailure(calleeDisplayName ?? 'Alex'));
    }
    return Right(
      TeamCallEntity(
        id: 'call-1',
        workspaceId: workspaceId,
        teamId: teamId,
        channelName: 'ch',
        callerUid: 'a',
        callerName: 'A',
        calleeUid: 'b',
        calleeName: calleeDisplayName ?? 'Alex',
        mediaType: mediaType,
        status: TeamCallStatus.ringing,
        createdAt: DateTime.utc(2026),
        inviteMode: inviteMode,
        inviteeUids: const ['b'],
      ),
    );
  }
}

class _FakeTeamCallFirestoreDatasource implements TeamCallFirestoreDatasource {
  @override
  Future<String> createCall(TeamCallModel call) async =>
      throw UnimplementedError();

  @override
  Future<void> updateCall({
    required String workspaceId,
    required String teamId,
    required String callId,
    required Map<String, dynamic> fields,
  }) async {}

  @override
  Future<bool> updateCallIfActive({
    required String workspaceId,
    required String teamId,
    required String callId,
    required Map<String, dynamic> fields,
  }) async => true;

  @override
  Stream<TeamCallModel?> watchCall({
    required String workspaceId,
    required String teamId,
    required String callId,
  }) => const Stream.empty();

  @override
  Stream<List<TeamCallModel>> watchCallHistory({
    required String workspaceId,
    required String teamId,
    required String participantUid,
    int limit = 30,
  }) => const Stream.empty();

  @override
  Stream<List<TeamCallModel>> watchIncomingRinging({
    required String workspaceId,
    required String teamId,
    required String calleeUid,
  }) => const Stream.empty();

  @override
  Stream<List<TeamCallModel>> watchIncomingRingingForUser(String calleeUid) =>
      const Stream.empty();
}

void main() {
  test('startOutgoingCall returns Left when callee not on app', () async {
    final repo = TeamCallRepository(
      _FakeTeamCallFirestoreDatasource(),
      _FakeStartDatasource(),
    );
    final result = await repo.startOutgoingCall(
      workspaceId: 'ws',
      teamId: 't',
      calleeGithubIds: const ['0'],
      calleeDisplayName: 'Alex',
      mediaType: CallMediaType.voice,
      inviteMode: TeamCallInviteMode.oneToOne,
    );
    expect(result.isLeft(), isTrue);
    result.fold(
      (f) => expect(f, isA<CalleeNotOnAppFailure>()),
      (_) => fail('expected failure'),
    );
  });
}

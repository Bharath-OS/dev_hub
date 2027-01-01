import 'package:dev_hub/features/calls/data/datasource/start_team_call_datasource.dart';
import 'package:dev_hub/features/calls/data/datasource/team_call_firestore_datasource.dart';
import 'package:dev_hub/features/calls/data/models/team_call_model.dart';
import 'package:dev_hub/features/calls/data/repository/team_call_repository_impl.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/domain/failures/start_team_call_failure.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

class _TrackingFirestore implements TeamCallFirestoreDatasource {
  Map<String, dynamic>? lastFields;
  bool rejectNextIfActive = false;

  @override
  Future<String> createCall(TeamCallModel call) async => call.id;

  @override
  Future<void> updateCall({
    required String workspaceId,
    required String teamId,
    required String callId,
    required Map<String, dynamic> fields,
  }) async {
    lastFields = Map<String, dynamic>.from(fields);
  }

  @override
  Future<bool> updateCallIfActive({
    required String workspaceId,
    required String teamId,
    required String callId,
    required Map<String, dynamic> fields,
  }) async {
    if (rejectNextIfActive) return false;
    await updateCall(
      workspaceId: workspaceId,
      teamId: teamId,
      callId: callId,
      fields: fields,
    );
    return true;
  }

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

class _UnusedStartDatasource implements StartTeamCallDatasource {
  @override
  Future<Either<StartTeamCallFailure, TeamCallEntity>> startCall({
    required String workspaceId,
    required String teamId,
    required CallMediaType mediaType,
    required TeamCallInviteMode inviteMode,
    String? teamDisplayName,
    List<String> calleeGithubIds = const [],
    String? calleeDisplayName,
  }) => throw UnimplementedError();
}

TeamCallEntity _groupCall() {
  return TeamCallEntity(
    id: 'g1',
    workspaceId: 'ws',
    teamId: '1',
    channelName: 'ch',
    callerUid: 'caller',
    callerName: 'Caller',
    calleeUid: '',
    calleeName: '',
    mediaType: CallMediaType.voice,
    status: TeamCallStatus.ringing,
    createdAt: DateTime.utc(2026, 1, 1),
    inviteMode: TeamCallInviteMode.selectedMembers,
    inviteeUids: const ['u1', 'u2'],
    participantResponses: const {},
  );
}

void main() {
  test('accept sets answeredAt for 1:1 call', () async {
    final ds = _TrackingFirestore();
    final repo = TeamCallRepository(ds, _UnusedStartDatasource());
    final call = TeamCallEntity(
      id: 'c1',
      workspaceId: 'ws',
      teamId: '1',
      channelName: 'ch',
      callerUid: 'a',
      callerName: 'A',
      calleeUid: 'b',
      calleeName: 'B',
      mediaType: CallMediaType.voice,
      status: TeamCallStatus.ringing,
      createdAt: DateTime.utc(2026, 1, 1),
    );

    await repo.respondToCall(
      call: call,
      response: TeamCallStatus.accepted,
      localFirebaseUid: 'b',
    );

    expect(ds.lastFields?['status'], 'accepted');
    expect(ds.lastFields?['answeredAt'], isA<FieldValue>());
  });

  test('group decline marks participant and ends when all declined', () async {
    final ds = _TrackingFirestore();
    final repo = TeamCallRepository(ds, _UnusedStartDatasource());
    final call = _groupCall().copyWith(
      participantResponses: const {'u1': 'declined'},
    );

    await repo.respondToCall(
      call: call,
      response: TeamCallStatus.declined,
      localFirebaseUid: 'u2',
    );

    expect(ds.lastFields?['status'], 'declined');
    expect((ds.lastFields?['participantResponses'] as Map)['u2'], 'declined');
    expect(ds.lastFields?['endedAt'], isA<FieldValue>());
  });

  test('endCall writes duration when provided', () async {
    final ds = _TrackingFirestore();
    final repo = TeamCallRepository(ds, _UnusedStartDatasource());
    final call = _groupCall();

    await repo.endCall(
      call: call,
      terminalStatus: TeamCallStatus.missed,
      durationSeconds: 0,
    );

    expect(ds.lastFields?['status'], 'missed');
    expect(ds.lastFields?['durationSeconds'], 0);
    expect(ds.lastFields?['endedAt'], isA<FieldValue>());
  });

  test('endCall is idempotent when datasource rejects second write', () async {
    final ds = _TrackingFirestore()..rejectNextIfActive = true;
    final repo = TeamCallRepository(ds, _UnusedStartDatasource());
    final call = _groupCall();

    final first = await repo.endCall(
      call: call,
      terminalStatus: TeamCallStatus.ended,
    );
    expect(first, isFalse);
    expect(ds.lastFields, isNull);
  });
}

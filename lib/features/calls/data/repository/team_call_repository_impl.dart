import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/features/calls/data/datasource/start_team_call_datasource.dart';
import 'package:dev_hub/features/calls/data/datasource/team_call_firestore_datasource.dart';
import 'package:dev_hub/features/calls/data/models/team_call_model.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/domain/failures/start_team_call_failure.dart';
import 'package:fpdart/fpdart.dart';

class TeamCallRepository {
  final TeamCallFirestoreDatasource _datasource;
  final StartTeamCallDatasource _startCallDatasource;

  TeamCallRepository(this._datasource, this._startCallDatasource);

  Future<Either<StartTeamCallFailure, TeamCallEntity>> startOutgoingCall({
    required String workspaceId,
    required String teamId,
    required String calleeGithubId,
    required String calleeDisplayName,
    required CallMediaType mediaType,
  }) {
    return _startCallDatasource.startOneToOne(
      workspaceId: workspaceId,
      teamId: teamId,
      calleeGithubId: calleeGithubId,
      calleeDisplayName: calleeDisplayName,
      mediaType: mediaType,
    );
  }

  Future<void> respondToCall({
    required TeamCallEntity call,
    required TeamCallStatus response,
  }) async {
    final now = DateTime.now();
    final fields = <String, dynamic>{
      'status': response.firestoreValue,
    };
    if (response == TeamCallStatus.accepted) {
      fields['answeredAt'] = Timestamp.fromDate(now);
    }
    if (response.isTerminal) {
      fields['endedAt'] = Timestamp.fromDate(now);
    }
    await _datasource.updateCall(
      workspaceId: call.workspaceId,
      teamId: call.teamId,
      callId: call.id,
      fields: fields,
    );
  }

  Future<void> endCall({
    required TeamCallEntity call,
    required TeamCallStatus terminalStatus,
    int? durationSeconds,
  }) async {
    final now = DateTime.now();
    await _datasource.updateCall(
      workspaceId: call.workspaceId,
      teamId: call.teamId,
      callId: call.id,
      fields: {
        'status': terminalStatus.firestoreValue,
        'endedAt': Timestamp.fromDate(now),
        if (durationSeconds != null) 'durationSeconds': durationSeconds,
      },
    );
  }

  Stream<TeamCallEntity?> watchCall(TeamCallEntity call) {
    return _datasource
        .watchCall(
          workspaceId: call.workspaceId,
          teamId: call.teamId,
          callId: call.id,
        )
        .map((m) => m?.toEntity());
  }

  Stream<List<TeamCallEntity>> watchIncomingRinging({
    required String workspaceId,
    required String teamId,
    required String calleeUid,
  }) {
    return _datasource
        .watchIncomingRinging(
          workspaceId: workspaceId,
          teamId: teamId,
          calleeUid: calleeUid,
        )
        .map((list) => list.map((m) => m.toEntity()).toList());
  }

  Stream<List<TeamCallEntity>> watchCallHistory({
    required String workspaceId,
    required String teamId,
    required String participantUid,
  }) {
    return _datasource
        .watchCallHistory(
          workspaceId: workspaceId,
          teamId: teamId,
          participantUid: participantUid,
        )
        .map((list) => list.map((m) => m.toEntity()).toList());
  }
}
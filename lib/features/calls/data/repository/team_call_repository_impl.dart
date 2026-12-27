import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/features/calls/data/datasource/start_team_call_datasource.dart';
import 'package:dev_hub/features/calls/data/datasource/team_call_firestore_datasource.dart';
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
    required CallMediaType mediaType,
    required TeamCallInviteMode inviteMode,
    String? teamDisplayName,
    List<String> calleeGithubIds = const [],
    String? calleeDisplayName,
  }) {
    return _startCallDatasource.startCall(
      workspaceId: workspaceId,
      teamId: teamId,
      mediaType: mediaType,
      inviteMode: inviteMode,
      teamDisplayName: teamDisplayName,
      calleeGithubIds: calleeGithubIds,
      calleeDisplayName: calleeDisplayName,
    );
  }

  Future<void> respondToCall({
    required TeamCallEntity call,
    required TeamCallStatus response,
    required String localFirebaseUid,
  }) async {
    final now = DateTime.now();

    if (call.isGroupCall && response != TeamCallStatus.accepted) {
      final responses = Map<String, String>.from(call.participantResponses);
      responses[localFirebaseUid] = response.firestoreValue;

      final invitees = call.effectiveInviteeUids;
      final allDeclined =
          invitees.isNotEmpty &&
          invitees.every(
            (uid) =>
                responses[uid] == TeamCallStatus.declined.firestoreValue ||
                responses[uid] == TeamCallStatus.missed.firestoreValue,
          );

      await _datasource.updateCallIfActive(
        workspaceId: call.workspaceId,
        teamId: call.teamId,
        callId: call.id,
        fields: {
          'participantResponses': responses,
          if (allDeclined) 'status': TeamCallStatus.declined.firestoreValue,
          if (allDeclined) 'endedAt': Timestamp.fromDate(now),
        },
      );
      return;
    }

    final fields = <String, dynamic>{'status': response.firestoreValue};
    if (response == TeamCallStatus.accepted) {
      fields['answeredAt'] = Timestamp.fromDate(now);
      if (call.isGroupCall) {
        final responses = Map<String, String>.from(call.participantResponses);
        responses[localFirebaseUid] = TeamCallStatus.accepted.firestoreValue;
        fields['participantResponses'] = responses;
      }
    }
    if (response.isTerminal) {
      fields['endedAt'] = Timestamp.fromDate(now);
    }
    await _datasource.updateCallIfActive(
      workspaceId: call.workspaceId,
      teamId: call.teamId,
      callId: call.id,
      fields: fields,
    );
  }

  /// Ends the call once. Concurrent ends from both sides are idempotent.
  Future<bool> endCall({
    required TeamCallEntity call,
    required TeamCallStatus terminalStatus,
    int? durationSeconds,
  }) async {
    final now = DateTime.now();
    return _datasource.updateCallIfActive(
      workspaceId: call.workspaceId,
      teamId: call.teamId,
      callId: call.id,
      fields: {
        'status': terminalStatus.firestoreValue,
        'endedAt': Timestamp.fromDate(now),
        'durationSeconds': ?durationSeconds,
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

  Stream<List<TeamCallEntity>> watchIncomingRingingForUser(String calleeUid) {
    return _datasource
        .watchIncomingRingingForUser(calleeUid)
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

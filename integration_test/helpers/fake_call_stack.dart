import 'dart:async';

import 'package:dev_hub/features/calls/data/datasource/start_team_call_datasource.dart';
import 'package:dev_hub/features/calls/data/datasource/team_call_firestore_datasource.dart';
import 'package:dev_hub/features/calls/data/models/team_call_model.dart';
import 'package:dev_hub/features/calls/data/repository/team_call_repository_impl.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/domain/failures/start_team_call_failure.dart';
import 'package:dev_hub/features/calls/presentation/services/call_permissions_service.dart';
import 'package:fpdart/fpdart.dart';

class FakeCallPermissionsService extends CallPermissionsService {
  @override
  Future<CallPermissionResult> ensureForCall(CallMediaType mediaType) async {
    return const CallPermissionResult(granted: true);
  }
}

class FakeStartTeamCallDatasource implements StartTeamCallDatasource {
  FakeStartTeamCallDatasource({this.calleeGithubIdNotOnApp = '0'});

  final String calleeGithubIdNotOnApp;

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
    final gid = calleeGithubIds.isNotEmpty ? calleeGithubIds.first : '';
    if (gid == calleeGithubIdNotOnApp) {
      return Left(CalleeNotOnAppFailure(calleeDisplayName ?? 'Callee'));
    }
    return Right(
      TeamCallEntity(
        id: 'call-integration-1',
        workspaceId: workspaceId,
        teamId: teamId,
        channelName: 'integration-channel',
        callerUid: 'caller-uid',
        callerName: 'Caller',
        calleeUid: 'callee-uid',
        calleeName: calleeDisplayName ?? 'Callee',
        mediaType: mediaType,
        status: TeamCallStatus.ringing,
        createdAt: DateTime.utc(2026, 6, 1),
        inviteMode: inviteMode,
        inviteeUids: const ['callee-uid'],
      ),
    );
  }
}

class FakeTeamCallFirestoreDatasource implements TeamCallFirestoreDatasource {
  FakeTeamCallFirestoreDatasource(this._ringingCall);

  final TeamCallEntity _ringingCall;

  @override
  Future<String> createCall(TeamCallModel call) async => call.id;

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
  }) {
    final c = _ringingCall;
    return Stream.value(
      TeamCallModel(
        id: c.id,
        workspaceId: c.workspaceId,
        teamId: c.teamId,
        channelName: c.channelName,
        callerUid: c.callerUid,
        callerName: c.callerName,
        calleeUid: c.calleeUid,
        calleeName: c.calleeName,
        mediaType: c.mediaType,
        status: c.status,
        createdAt: c.createdAt,
        answeredAt: c.answeredAt,
        endedAt: c.endedAt,
        durationSeconds: c.durationSeconds,
        inviteMode: c.inviteMode,
        inviteeUids: c.inviteeUids,
        inviteeNames: c.inviteeNames,
        teamDisplayName: c.teamDisplayName,
        participantResponses: c.participantResponses,
      ),
    );
  }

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

TeamCallRepository buildFakeTeamCallRepository({
  String calleeGithubIdNotOnApp = '0',
  TeamCallEntity? seedCall,
}) {
  final call =
      seedCall ??
      TeamCallEntity(
        id: 'call-integration-1',
        workspaceId: 'ws-integration',
        teamId: '1',
        channelName: 'integration-channel',
        callerUid: 'caller-uid',
        callerName: 'Caller',
        calleeUid: 'callee-uid',
        calleeName: 'Callee',
        mediaType: CallMediaType.voice,
        status: TeamCallStatus.ringing,
        createdAt: DateTime.utc(2026, 6, 1),
        inviteeUids: const ['callee-uid'],
      );
  return TeamCallRepository(
    FakeTeamCallFirestoreDatasource(call),
    FakeStartTeamCallDatasource(calleeGithubIdNotOnApp: calleeGithubIdNotOnApp),
  );
}

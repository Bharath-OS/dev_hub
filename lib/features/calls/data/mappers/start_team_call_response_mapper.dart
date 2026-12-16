import 'package:dev_hub/features/calls/data/models/team_call_model.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/domain/failures/start_team_call_failure.dart';
import 'package:fpdart/fpdart.dart';

Either<StartTeamCallFailure, TeamCallEntity> mapStartTeamCallResponse(
  Map<String, dynamic> data, {
  required String calleeDisplayName,
}) {
  final status = (data['status'] ?? '').toString();
  if (status == 'callee_not_on_app') {
    return Left(CalleeNotOnAppFailure(calleeDisplayName));
  }
  if (status == 'error') {
    return Left(_mapErrorCode(data['code']?.toString() ?? ''));
  }
  if (status != 'ok') {
    return Left(StartTeamCallRemoteFailure());
  }

  final callId = (data['callId'] ?? '').toString();
  if (callId.isEmpty) {
    return Left(StartTeamCallRemoteFailure());
  }

  final mediaRaw = (data['mediaType'] ?? 'voice').toString();
  final media = mediaRaw == 'video' ? CallMediaType.video : CallMediaType.voice;

  final model = TeamCallModel(
    id: callId,
    workspaceId: (data['workspaceId'] ?? '').toString(),
    teamId: (data['teamId'] ?? '').toString(),
    channelName: (data['channelName'] ?? '').toString(),
    callerUid: (data['callerUid'] ?? '').toString(),
    callerName: (data['callerName'] ?? '').toString(),
    calleeUid: (data['calleeUid'] ?? '').toString(),
    calleeName: (data['calleeName'] ?? '').toString(),
    mediaType: media,
    status: TeamCallStatus.ringing,
    createdAt: DateTime.now(),
  );
  return Right(model.toEntity());
}

StartTeamCallFailure _mapErrorCode(String code) {
  return switch (code) {
    'self_call' => SelfCallFailure(),
    'not_a_member' => NotTeamMemberFailure(),
    'callee_not_on_team' => CalleeNotOnTeamFailure(),
  _ => StartTeamCallRemoteFailure(),
  };
}
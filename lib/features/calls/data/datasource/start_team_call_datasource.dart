import 'package:cloud_functions/cloud_functions.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/call_user_messages.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/domain/failures/start_team_call_failure.dart';
import 'package:dev_hub/features/calls/data/mappers/start_team_call_response_mapper.dart';
import 'package:fpdart/fpdart.dart';

abstract interface class StartTeamCallDatasource {
  Future<Either<StartTeamCallFailure, TeamCallEntity>> startCall({
    required String workspaceId,
    required String teamId,
    required CallMediaType mediaType,
    required TeamCallInviteMode inviteMode,
    String? teamDisplayName,
    List<String> calleeGithubIds = const [],
    String? calleeDisplayName,
  });
}

class StartTeamCallDatasourceImpl implements StartTeamCallDatasource {
  final FirebaseFunctions _functions;

  StartTeamCallDatasourceImpl({FirebaseFunctions? functions})
      : _functions = functions ?? FirebaseFunctions.instance;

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
    try {
      final callable = _functions.httpsCallable('start_team_call');
      final payload = <String, dynamic>{
        'workspaceId': workspaceId,
        'teamId': teamId,
        'mediaType': mediaType == CallMediaType.video ? 'video' : 'voice',
        'inviteMode': inviteMode.firestoreValue,
        if (teamDisplayName != null && teamDisplayName.isNotEmpty)
          'teamDisplayName': teamDisplayName,
      };

      if (inviteMode == TeamCallInviteMode.oneToOne &&
          calleeGithubIds.isNotEmpty) {
        payload['calleeGithubId'] = calleeGithubIds.first;
        if (calleeDisplayName != null) {
          payload['calleeDisplayName'] = calleeDisplayName;
        }
      } else if (calleeGithubIds.isNotEmpty) {
        payload['calleeGithubIds'] = calleeGithubIds;
      }

      final result = await callable.call<Map<String, dynamic>>(payload);
      final data = Map<String, dynamic>.from(result.data as Map);
      return mapStartTeamCallResponse(
        data,
        calleeDisplayName: calleeDisplayName ?? 'Teammate',
      );
    } on FirebaseFunctionsException catch (e) {
      return Left(StartTeamCallRemoteFailure(CallUserMessages.startFailure(e)));
    } catch (_) {
      return Left(StartTeamCallRemoteFailure());
    }
  }
}
import 'package:cloud_functions/cloud_functions.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/domain/failures/start_team_call_failure.dart';
import 'package:dev_hub/features/calls/data/mappers/start_team_call_response_mapper.dart';
import 'package:fpdart/fpdart.dart';

abstract interface class StartTeamCallDatasource {
  Future<Either<StartTeamCallFailure, TeamCallEntity>> startOneToOne({
    required String workspaceId,
    required String teamId,
    required String calleeGithubId,
    required String calleeDisplayName,
    required CallMediaType mediaType,
  });
}

class StartTeamCallDatasourceImpl implements StartTeamCallDatasource {
  final FirebaseFunctions _functions;

  StartTeamCallDatasourceImpl({FirebaseFunctions? functions})
      : _functions = functions ?? FirebaseFunctions.instance;

  @override
  Future<Either<StartTeamCallFailure, TeamCallEntity>> startOneToOne({
    required String workspaceId,
    required String teamId,
    required String calleeGithubId,
    required String calleeDisplayName,
    required CallMediaType mediaType,
  }) async {
    try {
      final callable = _functions.httpsCallable('start_team_call');
      final result = await callable.call<Map<String, dynamic>>({
        'workspaceId': workspaceId,
        'teamId': teamId,
        'calleeGithubId': calleeGithubId,
        'mediaType': mediaType == CallMediaType.video ? 'video' : 'voice',
        'calleeDisplayName': calleeDisplayName,
      });
      final data = Map<String, dynamic>.from(result.data as Map);
      return mapStartTeamCallResponse(
        data,
        calleeDisplayName: calleeDisplayName,
      );
    } on FirebaseFunctionsException catch (e) {
      return Left(StartTeamCallRemoteFailure(e.message ?? 'Could not start the call.'));
    } catch (_) {
      return Left(StartTeamCallRemoteFailure());
    }
  }
}
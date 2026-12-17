import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/failures/start_team_call_failure.dart';
import 'package:dev_hub/features/calls/data/mappers/start_team_call_response_mapper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

void main() {
  test('maps callee_not_on_app', () {
    final result = mapStartTeamCallResponse(
      const {'status': 'callee_not_on_app'},
      calleeDisplayName: 'Alex',
    );
    expect(result, isA<Left<StartTeamCallFailure, dynamic>>());
    result.fold(
      (f) => expect(f, isA<CalleeNotOnAppFailure>()),
      (_) => fail('expected left'),
    );
  });

  test('maps success to TeamCallEntity', () {
    final result = mapStartTeamCallResponse(
      const {
        'status': 'ok',
        'callId': 'c1',
        'workspaceId': 'ws',
        'teamId': 't1',
        'channelName': 'ch',
        'callerUid': 'a',
        'callerName': 'Caller',
        'calleeUid': 'b',
        'calleeName': 'Callee',
        'mediaType': 'voice',
      },
      calleeDisplayName: 'Callee',
    );
    expect(result.isRight(), isTrue);
    result.fold(
      (_) => fail('expected right'),
      (call) {
        expect(call.id, 'c1');
        expect(call.status, TeamCallStatus.ringing);
        expect(call.mediaType, CallMediaType.voice);
      },
    );
  });

  test('maps not_authorized error', () {
    final result = mapStartTeamCallResponse(
      const {'status': 'error', 'code': 'not_authorized'},
      calleeDisplayName: 'X',
    );
    expect(result.fold((f) => f, (_) => null), isA<NotAuthorizedToCallFailure>());
  });

  test('maps self_call error', () {
    final result = mapStartTeamCallResponse(
      const {'status': 'error', 'code': 'self_call'},
      calleeDisplayName: 'X',
    );
    expect(result.fold((f) => f, (_) => null), isA<SelfCallFailure>());
  });
}
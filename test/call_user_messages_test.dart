import 'package:cloud_functions/cloud_functions.dart';
import 'package:dev_hub/features/calls/domain/call_user_messages.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps FirebaseFunctionsException by code only (ignores message)', () {
    expect(
      CallUserMessages.joinFailure(
        FirebaseFunctionsException(
          code: 'unavailable',
          message: 'raw server dump that must not appear',
        ),
      ),
      CallUserMessages.joinFailed,
    );
    expect(
      CallUserMessages.joinFailure(
        FirebaseFunctionsException(
          code: 'internal',
          message: 'short but still internal',
        ),
      ),
      CallUserMessages.joinServiceFailed,
    );
    expect(
      CallUserMessages.joinFailure(
        FirebaseFunctionsException(code: 'permission-denied', message: 'nope'),
      ),
      CallUserMessages.joinServiceFailed,
    );
  });

  test('maps generic errors to friendly join copy', () {
    expect(
      CallUserMessages.joinFailure(Exception('socket hang up')),
      CallUserMessages.joinFailed,
    );
  });

  test('maps start_team_call FirebaseFunctionsException by code only', () {
    expect(
      CallUserMessages.startFailure(
        FirebaseFunctionsException(
          code: 'unavailable',
          message: 'raw Cloud Functions dump that must not appear',
        ),
      ),
      CallUserMessages.startFailed,
    );
    expect(
      CallUserMessages.startFailure(
        FirebaseFunctionsException(
          code: 'permission-denied',
          message: 'INTERNAL_TRACE',
        ),
      ),
      CallUserMessages.startPermissionFailed,
    );
    expect(
      CallUserMessages.startFailure(
        FirebaseFunctionsException(code: 'internal', message: 'boom'),
      ),
      CallUserMessages.startServiceFailed,
    );
  });
}

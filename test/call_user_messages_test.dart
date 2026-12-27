import 'package:cloud_functions/cloud_functions.dart';
import 'package:dev_hub/features/calls/domain/call_user_messages.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps FirebaseFunctionsException to friendly join copy', () {
    expect(
      CallUserMessages.joinFailure(
        FirebaseFunctionsException(code: 'internal', message: ''),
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
}

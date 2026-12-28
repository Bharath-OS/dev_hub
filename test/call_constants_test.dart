import 'package:dev_hub/features/calls/domain/call_constants.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ringing timeout is 45 seconds', () {
    expect(CallConstants.ringingTimeout, const Duration(seconds: 45));
  });
}

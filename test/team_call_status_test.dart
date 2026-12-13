import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fromFirestore parses status names', () {
    expect(
      TeamCallStatusX.fromFirestore('ringing'),
      TeamCallStatus.ringing,
    );
    expect(
      TeamCallStatusX.fromFirestore('unknown'),
      TeamCallStatus.ended,
    );
  });

  test('terminal states', () {
    expect(TeamCallStatus.ringing.isTerminal, isFalse);
    expect(TeamCallStatus.missed.isTerminal, isTrue);
  });
}
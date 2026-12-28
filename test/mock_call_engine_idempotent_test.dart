import 'package:flutter_test/flutter_test.dart';

import 'mock_call_engine.dart';

void main() {
  test('leaveChannel and dispose are idempotent', () async {
    final engine = MockCallEngine();
    await engine.leaveChannel();
    await engine.leaveChannel();
    expect(engine.leaveCount, 1);

    await engine.dispose();
    await engine.dispose();
    expect(engine.disposeCount, 1);
    expect(engine.leaveCount, 1);
  });
}

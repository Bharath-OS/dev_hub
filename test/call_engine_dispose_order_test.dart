import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:flutter_test/flutter_test.dart';

import 'mock_call_engine.dart';

void main() {
  test('dispose leaves then releases, and is idempotent', () async {
    final engine = MockCallEngine();
    await engine.joinChannel(
      token: 't',
      channelId: 'c',
      uid: 7,
      mediaType: CallMediaType.voice,
      appId: 'app',
    );

    await engine.dispose();
    expect(engine.lifecycleOps, ['leave', 'release']);
    expect(engine.leaveCount, 1);
    expect(engine.disposeCount, 1);

    await engine.dispose();
    expect(engine.lifecycleOps, ['leave', 'release']);
    expect(engine.disposeCount, 1);
  });

  test('leave before dispose still releases once', () async {
    final engine = MockCallEngine();
    await engine.joinChannel(
      token: 't',
      channelId: 'c',
      uid: 3,
      mediaType: CallMediaType.voice,
      appId: 'app',
    );
    await engine.leaveChannel();
    await engine.leaveChannel();
    expect(engine.leaveCount, 1);

    await engine.dispose();
    expect(engine.lifecycleOps, ['leave', 'release']);
    expect(engine.disposeCount, 1);
  });
}

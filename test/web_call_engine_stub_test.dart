import 'package:dev_hub/features/calls/data/web_call_engine_stub.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('web call engine stub joins without throwing', () async {
    final engine = AgoraCallEngineImpl();
    await engine.joinChannel(
      token: 't',
      channelId: 'c',
      uid: 1,
      mediaType: CallMediaType.voice,
      appId: 'app',
    );
    await engine.dispose();
  });
}

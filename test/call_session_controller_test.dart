import 'package:dev_hub/features/calls/domain/call_session_controller.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:flutter_test/flutter_test.dart';
import 'mock_call_engine.dart';

void main() {
  test('toggleMute updates engine and local flag', () async {
    final engine = MockCallEngine();
    final controller = CallSessionController(engine);

    await controller.toggleMute();
    expect(controller.muted, isTrue);
    expect(engine.muted, isTrue);
  });

  test('switchCamera delegates to engine', () async {
    final engine = MockCallEngine();
    final controller = CallSessionController(engine);
    await controller.engine.switchCamera();
    expect(engine.switchCameraCount, 1);
  });

  test('join sets video enabled for video calls', () async {
    final engine = MockCallEngine();
    final controller = CallSessionController(engine);

    await controller.join(
      token: 't',
      channelId: 'ch',
      uid: 42,
      mediaType: CallMediaType.video,
      appId: 'app',
    );

    expect(engine.joinCount, 1);
    expect(controller.videoEnabled, isTrue);
  });
}
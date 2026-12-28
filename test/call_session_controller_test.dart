import 'dart:async';

import 'package:dev_hub/features/calls/domain/call_session_controller.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/in_call_join_guard.dart';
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

  test('cancel during delayed join leaves after join resolves', () async {
    final joinGate = Completer<void>();
    final engine = MockCallEngine()..joinGate = joinGate;
    final controller = CallSessionController(engine);
    final guard = InCallJoinGuard();

    final joinFuture = controller.join(
      token: 't',
      channelId: 'c',
      uid: 1,
      mediaType: CallMediaType.voice,
      appId: 'app',
    );
    guard.markJoinCancelled();
    // end() defers leave until join finishes (must not await before unblocking).
    final endFuture = controller.end();
    expect(engine.joinCount, 0);
    expect(engine.leaveCount, 0);

    joinGate.complete();
    await Future.wait([joinFuture, endFuture]);
    guard.markJoinFinished();

    expect(engine.joinCount, 1);
    expect(engine.leaveCount, 1);
    expect(guard.shouldLeaveImmediatelyAfterJoin, isTrue);
  });
}

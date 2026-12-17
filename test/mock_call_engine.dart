import 'dart:async';

import 'package:dev_hub/features/calls/domain/call_engine.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';

class MockCallEngine implements CallEngine {
  final StreamController<CallConnectionQuality> _quality =
      StreamController.broadcast();

  int joinCount = 0;
  int leaveCount = 0;
  int previewCount = 0;
  int switchCameraCount = 0;
  bool muted = false;
  bool videoEnabled = true;
  bool speaker = false;

  @override
  Stream<CallConnectionQuality> get connectionQuality => _quality.stream;

  @override
  Future<void> dispose() async {
    await _quality.close();
  }

  @override
  Future<void> startLocalPreview({
    required String appId,
    required CallMediaType mediaType,
  }) async {
    previewCount++;
  }

  @override
  Future<void> joinChannel({
    required String token,
    required String channelId,
    required int uid,
    required CallMediaType mediaType,
    required String appId,
  }) async {
    joinCount++;
    _quality.add(CallConnectionQuality.good);
  }

  @override
  Future<void> leaveChannel() async {
    leaveCount++;
    _quality.add(CallConnectionQuality.disconnected);
  }

  @override
  Future<void> setMuted(bool muted) async {
    this.muted = muted;
  }

  @override
  Future<void> setSpeakerphone(bool enabled) async {
    speaker = enabled;
  }

  @override
  Future<void> setVideoEnabled(bool enabled) async {
    videoEnabled = enabled;
  }

  @override
  Future<void> switchCamera() async {
    switchCameraCount++;
  }
}
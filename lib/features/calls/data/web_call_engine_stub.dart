import 'dart:async';

import 'package:dev_hub/features/calls/domain/call_engine.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';

/// Web placeholder — live RTC is only available in the mobile app.
class AgoraCallEngineImpl implements CallEngine {
  final StreamController<CallConnectionQuality> _quality =
      StreamController<CallConnectionQuality>.broadcast();

  @override
  Stream<CallConnectionQuality> get connectionQuality => _quality.stream;

  @override
  Future<void> dispose() async {
    await _quality.close();
  }

  @override
  Future<void> joinChannel({
    required String token,
    required String channelId,
    required int uid,
    required CallMediaType mediaType,
    required String appId,
  }) async {}

  @override
  Future<void> leaveChannel() async {}

  @override
  Future<void> setMuted(bool muted) async {}

  @override
  Future<void> setSpeakerphone(bool enabled) async {}

  @override
  Future<void> setVideoEnabled(bool enabled) async {}

  @override
  Future<void> startLocalPreview({
    required String appId,
    required CallMediaType mediaType,
  }) async {}

  @override
  Future<void> switchCamera() async {}
}

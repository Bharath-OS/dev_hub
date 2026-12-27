import 'dart:async';

import 'package:dev_hub/features/calls/domain/call_engine.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';

class MockCallEngine implements CallEngine {
  final StreamController<CallConnectionQuality> _quality =
      StreamController.broadcast();
  final StreamController<int?> _remoteUid = StreamController.broadcast();

  int joinCount = 0;
  int leaveCount = 0;
  int previewCount = 0;
  int switchCameraCount = 0;
  int disposeCount = 0;
  bool muted = false;
  bool videoEnabled = true;
  bool speaker = false;
  bool _left = false;
  bool _disposed = false;

  @override
  Stream<CallConnectionQuality> get connectionQuality => _quality.stream;

  @override
  Stream<int?> get remoteUid => _remoteUid.stream;

  void emitRemoteUid(int? uid) {
    if (!_remoteUid.isClosed) _remoteUid.add(uid);
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    disposeCount++;
    await leaveChannel();
    if (!_quality.isClosed) await _quality.close();
    if (!_remoteUid.isClosed) await _remoteUid.close();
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
    _left = false;
    _quality.add(CallConnectionQuality.good);
  }

  @override
  Future<void> leaveChannel() async {
    if (_left || _disposed) return;
    _left = true;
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

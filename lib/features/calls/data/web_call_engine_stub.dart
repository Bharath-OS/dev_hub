import 'dart:async';

import 'package:dev_hub/features/calls/domain/call_engine.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';

/// Web placeholder — live RTC is only available in the mobile app.
class AgoraCallEngineImpl implements CallEngine {
  final StreamController<CallConnectionQuality> _quality =
      StreamController<CallConnectionQuality>.broadcast();
  final StreamController<int?> _remoteUid = StreamController<int?>.broadcast();
  final StreamController<CallRemoteOfflineEvent> _remoteOffline =
      StreamController<CallRemoteOfflineEvent>.broadcast();
  bool _disposed = false;
  bool _left = false;

  @override
  Stream<CallConnectionQuality> get connectionQuality => _quality.stream;

  @override
  Stream<int?> get remoteUid => _remoteUid.stream;

  @override
  Stream<CallRemoteOfflineEvent> get remoteOffline => _remoteOffline.stream;

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    await leaveChannel();
    if (_disposed) return;
    _disposed = true;
    if (!_quality.isClosed) await _quality.close();
    if (!_remoteUid.isClosed) await _remoteUid.close();
    if (!_remoteOffline.isClosed) await _remoteOffline.close();
  }

  @override
  Future<void> joinChannel({
    required String token,
    required String channelId,
    required int uid,
    required CallMediaType mediaType,
    required String appId,
  }) async {
    _left = false;
  }

  @override
  Future<void> leaveChannel() async {
    if (_left) return;
    _left = true;
    if (!_quality.isClosed) {
      _quality.add(CallConnectionQuality.disconnected);
    }
  }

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

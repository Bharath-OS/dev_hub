import 'dart:async';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:dev_hub/features/calls/domain/call_engine.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';

class AgoraCallEngineImpl implements CallEngine {
  RtcEngine? _engine;
  final StreamController<CallConnectionQuality> _quality =
      StreamController.broadcast();
  final StreamController<int?> _remoteUid = StreamController.broadcast();
  int? _latestRemoteUid;

  @override
  Stream<CallConnectionQuality> get connectionQuality => _quality.stream;

  Stream<int?> get remoteUid => _remoteUid.stream;

  int? get latestRemoteUid => _latestRemoteUid;

  Future<RtcEngine> _ensureEngine(String appId) async {
    if (_engine != null) return _engine!;
    final engine = createAgoraRtcEngine();
    await engine.initialize(
      RtcEngineContext(
        appId: appId,
        channelProfile: ChannelProfileType.channelProfileCommunication,
      ),
    );
    engine.registerEventHandler(
      RtcEngineEventHandler(
        onNetworkQuality: (connection, remoteUid, txQuality, rxQuality) {
          final q = _mapQuality(rxQuality.index);
          _quality.add(q);
        },
        onConnectionStateChanged: (connection, state, reason) {
          if (state == ConnectionStateType.connectionStateDisconnected) {
            _quality.add(CallConnectionQuality.disconnected);
          }
        },
        onUserJoined: (connection, remoteUid, elapsed) {
          _latestRemoteUid = remoteUid;
          _remoteUid.add(remoteUid);
        },
        onUserOffline: (connection, remoteUid, reason) {
          if (_latestRemoteUid == remoteUid) {
            _latestRemoteUid = null;
            _remoteUid.add(null);
          }
        },
      ),
    );
    _engine = engine;
    return engine;
  }

  CallConnectionQuality _mapQuality(int index) {
    return switch (index) {
      <= 1 => CallConnectionQuality.excellent,
      2 => CallConnectionQuality.good,
      3 || 4 => CallConnectionQuality.poor,
      _ => CallConnectionQuality.unknown,
    };
  }

  @override
  Future<void> startLocalPreview({
    required String appId,
    required CallMediaType mediaType,
  }) async {
    if (mediaType != CallMediaType.video) return;
    final engine = await _ensureEngine(appId);
    await engine.enableVideo();
    await engine.startPreview();
  }

  @override
  Future<void> joinChannel({
    required String token,
    required String channelId,
    required int uid,
    required CallMediaType mediaType,
    required String appId,
  }) async {
    final engine = await _ensureEngine(appId);
    await engine.enableAudio();
    if (mediaType == CallMediaType.video) {
      await engine.enableVideo();
      await engine.startPreview();
    } else {
      await engine.disableVideo();
    }
    await engine.joinChannel(
      token: token,
      channelId: channelId,
      uid: uid,
      options: const ChannelMediaOptions(
        channelProfile: ChannelProfileType.channelProfileCommunication,
        clientRoleType: ClientRoleType.clientRoleBroadcaster,
      ),
    );
    _quality.add(CallConnectionQuality.good);
  }

  @override
  Future<void> leaveChannel() async {
    await _engine?.leaveChannel();
    _quality.add(CallConnectionQuality.disconnected);
  }

  @override
  Future<void> setMuted(bool muted) async {
    await _engine?.muteLocalAudioStream(muted);
  }

  @override
  Future<void> setVideoEnabled(bool enabled) async {
    if (enabled) {
      await _engine?.enableVideo();
    } else {
      await _engine?.disableVideo();
    }
  }

  @override
  Future<void> switchCamera() async {
    await _engine?.switchCamera();
  }

  @override
  Future<void> setSpeakerphone(bool enabled) async {
    await _engine?.setEnableSpeakerphone(enabled);
  }

  @override
  Future<void> dispose() async {
    await _quality.close();
    await _remoteUid.close();
    await _engine?.release();
    _engine = null;
  }

  /// Local preview / diagnostics (in-call UI only).
  RtcEngine? get rtcEngine => _engine;
}

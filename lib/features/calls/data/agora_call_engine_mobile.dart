import 'dart:async';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:dev_hub/features/calls/domain/call_engine.dart';
import 'package:dev_hub/features/calls/domain/call_join_leave_coordinator.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';

class AgoraCallEngineImpl implements CallEngine {
  RtcEngine? _engine;
  final StreamController<CallConnectionQuality> _quality =
      StreamController.broadcast();
  final StreamController<int?> _remoteUid = StreamController.broadcast();
  final StreamController<CallRemoteOfflineEvent> _remoteOffline =
      StreamController.broadcast();
  final Set<int> _remoteUids = <int>{};
  final CallJoinLeaveCoordinator _joinLeave = CallJoinLeaveCoordinator();
  int? _latestRemoteUid;
  bool _disposed = false;
  Future<void>? _leaveInFlight;

  @override
  Stream<CallConnectionQuality> get connectionQuality => _quality.stream;

  @override
  Stream<int?> get remoteUid => _remoteUid.stream;

  @override
  Stream<CallRemoteOfflineEvent> get remoteOffline => _remoteOffline.stream;

  int? get latestRemoteUid => _latestRemoteUid;

  Future<RtcEngine> _ensureEngine(String appId) async {
    if (_disposed) {
      throw StateError('Call engine already disposed');
    }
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
          if (!_quality.isClosed) _quality.add(q);
        },
        onConnectionStateChanged: (connection, state, reason) {
          if (state == ConnectionStateType.connectionStateDisconnected) {
            if (!_quality.isClosed) {
              _quality.add(CallConnectionQuality.disconnected);
            }
          }
        },
        onUserJoined: (connection, remoteUid, elapsed) {
          _remoteUids.add(remoteUid);
          _latestRemoteUid = remoteUid;
          if (!_remoteUid.isClosed) _remoteUid.add(remoteUid);
        },
        onUserOffline: (connection, remoteUid, reason) {
          _remoteUids.remove(remoteUid);
          final dropped = reason == UserOfflineReasonType.userOfflineDropped;
          if (_latestRemoteUid == remoteUid) {
            _latestRemoteUid =
                _remoteUids.isEmpty ? null : _remoteUids.last;
          }
          if (!_remoteOffline.isClosed) {
            _remoteOffline.add(
              CallRemoteOfflineEvent(
                uid: remoteUid,
                dropped: dropped,
                remainingRemoteCount: _remoteUids.length,
              ),
            );
          }
          if (_remoteUids.isEmpty) {
            if (!_remoteUid.isClosed) _remoteUid.add(null);
          } else if (!_remoteUid.isClosed) {
            _remoteUid.add(_latestRemoteUid);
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
    // beginJoin clears "left" — leave during this window must defer until
    // after joinChannel returns or the channel stays joined.
    _joinLeave.beginJoin();
    try {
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
      if (!_quality.isClosed) _quality.add(CallConnectionQuality.good);
    } finally {
      if (_joinLeave.endJoin()) {
        // Propagates to any End caller awaiting the deferred leave future.
        await leaveChannel();
      }
    }
  }

  @override
  Future<void> leaveChannel() {
    final deferred = _joinLeave.leaveOrDefer();
    if (deferred != null) return deferred;

    final inFlight = _leaveInFlight;
    if (inFlight != null) return inFlight;

    final future = () async {
      try {
        await _engine?.leaveChannel();
        if (!_quality.isClosed) {
          _quality.add(CallConnectionQuality.disconnected);
        }
        _joinLeave.markLeaveComplete();
      } catch (e, st) {
        _joinLeave.markLeaveFailed(e, st);
        rethrow;
      } finally {
        _leaveInFlight = null;
      }
    }();
    _leaveInFlight = future;
    return future;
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
    if (_disposed) return;
    // Leave first (await any in-flight leave), then mark disposed and release.
    await leaveChannel();
    if (_disposed) return;
    _disposed = true;
    if (!_quality.isClosed) await _quality.close();
    if (!_remoteUid.isClosed) await _remoteUid.close();
    if (!_remoteOffline.isClosed) await _remoteOffline.close();
    final engine = _engine;
    _engine = null;
    await engine?.release();
  }

  /// Local preview / diagnostics (in-call UI only).
  RtcEngine? get rtcEngine => _engine;
}

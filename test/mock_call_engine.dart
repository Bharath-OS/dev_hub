import 'dart:async';

import 'package:dev_hub/features/calls/domain/call_engine.dart';
import 'package:dev_hub/features/calls/domain/call_join_leave_coordinator.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';

class MockCallEngine implements CallEngine {
  final StreamController<CallConnectionQuality> _quality =
      StreamController.broadcast();
  final StreamController<int?> _remoteUid = StreamController.broadcast();
  final StreamController<CallRemoteOfflineEvent> _remoteOffline =
      StreamController.broadcast();
  final CallJoinLeaveCoordinator _joinLeave = CallJoinLeaveCoordinator();

  final List<String> lifecycleOps = <String>[];

  int joinCount = 0;
  int leaveCount = 0;
  int previewCount = 0;
  int switchCameraCount = 0;
  int disposeCount = 0;
  bool muted = false;
  bool videoEnabled = true;
  bool speaker = false;
  bool _disposed = false;
  final Set<int> _remoteUids = <int>{};

  /// When set, [joinChannel] waits until this completes (cancel-during-join tests).
  Completer<void>? joinGate;

  /// Optional hook invoked after [beginJoin] (simulates post-_left=false work).
  Future<void> Function()? afterJoinStarted;

  /// When set, the next real (non-deferred) [leaveChannel] throws this error.
  Object? leaveError;

  @override
  Stream<CallConnectionQuality> get connectionQuality => _quality.stream;

  @override
  Stream<int?> get remoteUid => _remoteUid.stream;

  @override
  Stream<CallRemoteOfflineEvent> get remoteOffline => _remoteOffline.stream;

  bool get hasLeft => _joinLeave.left;

  void emitRemoteUid(int? uid) {
    if (uid != null) {
      _remoteUids.add(uid);
      if (!_remoteUid.isClosed) _remoteUid.add(uid);
      return;
    }
    _remoteUids.clear();
    if (!_remoteUid.isClosed) _remoteUid.add(null);
  }

  void emitRemoteOffline({
    required int uid,
    bool dropped = false,
  }) {
    _remoteUids.remove(uid);
    if (!_remoteOffline.isClosed) {
      _remoteOffline.add(
        CallRemoteOfflineEvent(
          uid: uid,
          dropped: dropped,
          remainingRemoteCount: _remoteUids.length,
        ),
      );
    }
    if (_remoteUids.isEmpty) {
      if (!_remoteUid.isClosed) _remoteUid.add(null);
    } else if (!_remoteUid.isClosed) {
      _remoteUid.add(_remoteUids.last);
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    await leaveChannel();
    if (_disposed) return;
    _disposed = true;
    disposeCount++;
    lifecycleOps.add('release');
    if (!_quality.isClosed) await _quality.close();
    if (!_remoteUid.isClosed) await _remoteUid.close();
    if (!_remoteOffline.isClosed) await _remoteOffline.close();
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
    // Mirrors AgoraCallEngineImpl: clear left, then await join work.
    _joinLeave.beginJoin();
    try {
      final midJoin = afterJoinStarted;
      if (midJoin != null) await midJoin();
      final gate = joinGate;
      if (gate != null) await gate.future;
      joinCount++;
      _quality.add(CallConnectionQuality.good);
    } finally {
      if (_joinLeave.endJoin()) {
        await leaveChannel();
      }
    }
  }

  @override
  Future<void> leaveChannel() async {
    final deferred = _joinLeave.leaveOrDefer();
    if (deferred != null) {
      await deferred;
      return;
    }
    leaveCount++;
    lifecycleOps.add('leave');
    final error = leaveError;
    if (error != null) {
      leaveError = null;
      _joinLeave.markLeaveFailed(error, StackTrace.current);
      Error.throwWithStackTrace(error, StackTrace.current);
    }
    _joinLeave.markLeaveComplete();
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

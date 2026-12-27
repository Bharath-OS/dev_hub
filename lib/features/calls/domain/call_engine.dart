import 'package:dev_hub/features/calls/domain/call_types.dart';

/// In-call media controls and quality surfaced for UI (Agora-backed in prod).
enum CallConnectionQuality { unknown, excellent, good, poor, disconnected }

class CallEngineSession {
  final String channelId;
  final int localUid;
  final CallMediaType mediaType;

  const CallEngineSession({
    required this.channelId,
    required this.localUid,
    required this.mediaType,
  });
}

/// Emitted when a remote participant leaves the RTC channel.
class CallRemoteOfflineEvent {
  final int uid;
  final bool dropped;
  final int remainingRemoteCount;

  const CallRemoteOfflineEvent({
    required this.uid,
    required this.dropped,
    required this.remainingRemoteCount,
  });
}

/// Abstraction over Agora RTC so tests and future engines stay swappable.
abstract class CallEngine {
  Stream<CallConnectionQuality> get connectionQuality;

  /// Latest remote participant uid; `null` when no remotes remain.
  Stream<int?> get remoteUid;

  /// Fires for each remote offline (incl. network drop) with remaining count.
  Stream<CallRemoteOfflineEvent> get remoteOffline;

  Future<void> joinChannel({
    required String token,
    required String channelId,
    required int uid,
    required CallMediaType mediaType,
    required String appId,
  });

  /// Camera preview before joining a channel (outgoing video / ringing).
  Future<void> startLocalPreview({
    required String appId,
    required CallMediaType mediaType,
  });

  /// Leave the channel once. Safe to call multiple times.
  Future<void> leaveChannel();

  Future<void> setMuted(bool muted);

  Future<void> setVideoEnabled(bool enabled);

  Future<void> switchCamera();

  Future<void> setSpeakerphone(bool enabled);

  /// Leave (if needed) then release. Safe to call multiple times; never
  /// releases before leave completes.
  Future<void> dispose();
}

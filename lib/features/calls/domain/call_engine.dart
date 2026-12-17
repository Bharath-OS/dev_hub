import 'package:dev_hub/features/calls/domain/call_types.dart';

/// In-call media controls and quality surfaced for UI (Agora-backed in prod).
enum CallConnectionQuality {
  unknown,
  excellent,
  good,
  poor,
  disconnected,
}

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

/// Abstraction over Agora RTC so tests and future engines stay swappable.
abstract class CallEngine {
  Stream<CallConnectionQuality> get connectionQuality;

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

  Future<void> leaveChannel();

  Future<void> setMuted(bool muted);

  Future<void> setVideoEnabled(bool enabled);

  Future<void> switchCamera();

  Future<void> setSpeakerphone(bool enabled);

  Future<void> dispose();
}
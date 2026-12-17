import 'package:dev_hub/features/calls/domain/call_engine.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';

/// Orchestrates [CallEngine] mute/video/speaker for the in-call UI.
class CallSessionController {
  final CallEngine engine;

  bool muted = false;
  bool videoEnabled = true;
  bool speakerOn = false;
  CallConnectionQuality quality = CallConnectionQuality.unknown;

  CallSessionController(this.engine) {
    engine.connectionQuality.listen((q) => quality = q);
  }

  Future<void> startLocalPreview({
    required String appId,
    required CallMediaType mediaType,
  }) {
    videoEnabled = mediaType == CallMediaType.video;
    return engine.startLocalPreview(appId: appId, mediaType: mediaType);
  }

  Future<void> join({
    required String token,
    required String channelId,
    required int uid,
    required CallMediaType mediaType,
    required String appId,
  }) {
    videoEnabled = mediaType == CallMediaType.video;
    return engine.joinChannel(
      token: token,
      channelId: channelId,
      uid: uid,
      mediaType: mediaType,
      appId: appId,
    );
  }

  Future<void> toggleMute() async {
    muted = !muted;
    await engine.setMuted(muted);
  }

  Future<void> toggleVideo() async {
    videoEnabled = !videoEnabled;
    await engine.setVideoEnabled(videoEnabled);
  }

  Future<void> toggleSpeaker() async {
    speakerOn = !speakerOn;
    await engine.setSpeakerphone(speakerOn);
  }

  Future<void> end() => engine.leaveChannel();

  Future<void> dispose() => engine.dispose();
}
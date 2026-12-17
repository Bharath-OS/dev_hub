import 'package:audioplayers/audioplayers.dart';
import 'package:dev_hub/features/calls/domain/call_ringtone_service.dart';

/// Plays bundled looped tones for outgoing and incoming calls.
class AudioplayersCallRingtoneService implements CallRingtoneService {
  final AudioPlayer _player = AudioPlayer();

  @override
  Future<void> playOutgoingRingback() async {
    await stop();
    await _player.setReleaseMode(ReleaseMode.loop);
    await _player.play(AssetSource('sounds/outgoing_ringback.mp3'));
  }

  @override
  Future<void> playIncomingRingtone() async {
    await stop();
    await _player.setReleaseMode(ReleaseMode.loop);
    await _player.play(AssetSource('sounds/incoming_ringtone.mp3'));
  }

  @override
  Future<void> stop() async {
    await _player.stop();
  }

  @override
  Future<void> dispose() async {
    await stop();
    await _player.dispose();
  }
}
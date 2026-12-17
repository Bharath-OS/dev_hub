/// Injectable abstraction for call ringtones (outgoing ringback + incoming ring).
abstract interface class CallRingtoneService {
  Future<void> playOutgoingRingback();

  Future<void> playIncomingRingtone();

  Future<void> stop();

  Future<void> dispose();
}

/// No-op implementation for tests and environments without audio.
final class NoOpCallRingtoneService implements CallRingtoneService {
  const NoOpCallRingtoneService();

  @override
  Future<void> dispose() async {}

  @override
  Future<void> playIncomingRingtone() async {}

  @override
  Future<void> playOutgoingRingback() async {}

  @override
  Future<void> stop() async {}
}
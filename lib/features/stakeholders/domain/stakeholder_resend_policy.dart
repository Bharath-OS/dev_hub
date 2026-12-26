/// Resend email cooldown for pending stakeholder invites.
abstract final class StakeholderResendPolicy {
  StakeholderResendPolicy._();

  static const Duration cooldown = Duration(minutes: 5);

  static bool canResend({required DateTime? lastNotifiedAt, DateTime? now}) {
    final anchor = lastNotifiedAt;
    if (anchor == null) return true;
    final clock = now ?? DateTime.now();
    return clock.difference(anchor.toUtc()) >= cooldown;
  }

  static Duration? timeUntilResend({
    required DateTime? lastNotifiedAt,
    DateTime? now,
  }) {
    if (lastNotifiedAt == null) return null;
    final clock = (now ?? DateTime.now()).toUtc();
    final elapsed = clock.difference(lastNotifiedAt.toUtc());
    if (elapsed >= cooldown) return null;
    return cooldown - elapsed;
  }
}

class StakeholderResendCooldownException implements Exception {
  final Duration remaining;

  const StakeholderResendCooldownException(this.remaining);

  @override
  String toString() {
    final minutes = remaining.inMinutes;
    final seconds = remaining.inSeconds % 60;
    if (minutes > 0) {
      return 'Wait ${minutes}m before resending this invite.';
    }
    return 'Wait ${seconds}s before resending this invite.';
  }
}

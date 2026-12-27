/// Resend email cooldown for pending stakeholder invites.
abstract final class StakeholderResendPolicy {
  StakeholderResendPolicy._();

  static const Duration cooldown = Duration(minutes: 5);

  /// When [deliveryFailed] is true, cooldown is skipped so the user can retry
  /// a failed send immediately. Server-side triggers have no cooldown either —
  /// any `lastNotifiedAt` change re-sends.
  static bool canResend({
    required DateTime? lastNotifiedAt,
    DateTime? now,
    bool deliveryFailed = false,
  }) {
    if (deliveryFailed) return true;
    final anchor = lastNotifiedAt;
    if (anchor == null) return true;
    final clock = now ?? DateTime.now();
    return clock.difference(anchor.toUtc()) >= cooldown;
  }

  static Duration? timeUntilResend({
    required DateTime? lastNotifiedAt,
    DateTime? now,
    bool deliveryFailed = false,
  }) {
    if (deliveryFailed) return null;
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

  String get message {
    final minutes = remaining.inMinutes;
    final seconds = remaining.inSeconds % 60;
    if (minutes > 0) {
      return 'Wait ${minutes}m before resending this invite.';
    }
    return 'Wait ${seconds}s before resending this invite.';
  }

  @override
  String toString() => message;
}

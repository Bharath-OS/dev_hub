import 'package:dev_hub/features/stakeholders/domain/stakeholder_resend_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StakeholderResendPolicy', () {
    final now = DateTime.utc(2026, 6, 1, 12, 0);

    test('allows resend when never notified', () {
      expect(
        StakeholderResendPolicy.canResend(lastNotifiedAt: null, now: now),
        isTrue,
      );
    });

    test('blocks resend inside cooldown window', () {
      final last = now.subtract(const Duration(minutes: 2));
      expect(
        StakeholderResendPolicy.canResend(lastNotifiedAt: last, now: now),
        isFalse,
      );
      final remaining = StakeholderResendPolicy.timeUntilResend(
        lastNotifiedAt: last,
        now: now,
      );
      expect(remaining, const Duration(minutes: 3));
    });

    test('allows resend after cooldown', () {
      final last = now.subtract(const Duration(minutes: 6));
      expect(
        StakeholderResendPolicy.canResend(lastNotifiedAt: last, now: now),
        isTrue,
      );
    });

    test('bypasses cooldown when prior delivery failed', () {
      final last = now.subtract(const Duration(minutes: 1));
      expect(
        StakeholderResendPolicy.canResend(
          lastNotifiedAt: last,
          now: now,
          deliveryFailed: true,
        ),
        isTrue,
      );
      expect(
        StakeholderResendPolicy.timeUntilResend(
          lastNotifiedAt: last,
          now: now,
          deliveryFailed: true,
        ),
        isNull,
      );
    });
  });
}

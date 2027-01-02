import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('missing plan and status default instead of throwing', () {
    final info = SubscriptionInfo.fromMap({
      'razorpaySubscriptionId': 42,
      'period': 'yearly',
    });

    expect(info.plan, 'free');
    expect(info.status, 'active');
    expect(info.razorpaySubscriptionId, '42');
    expect(info.period, 'yearly');
  });
}

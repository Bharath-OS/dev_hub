import 'package:dev_hub/features/subscription/domain/subscription_savings_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('computes yearly savings vs monthly list price', () {
    expect(
      SubscriptionSavingsCalculator.yearlySavingsPercent(
        monthlyAmountPaise: 39900,
        yearlyAmountPaise: 399900,
      ),
      16,
    );
  });

  test('returns null when yearly is not cheaper', () {
    expect(
      SubscriptionSavingsCalculator.yearlySavingsPercent(
        monthlyAmountPaise: 10000,
        yearlyAmountPaise: 130000,
      ),
      isNull,
    );
  });
}
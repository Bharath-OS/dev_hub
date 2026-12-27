import 'package:dev_hub/features/subscription/domain/subscription_price_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ctaPriceLabel never empty; uses yearly fallback', () {
    expect(SubscriptionPriceFormatter.ctaPriceLabel(), '₹3,999/year');
  });

  test('ctaPriceLabel formats monthly and yearly from paise', () {
    expect(
      SubscriptionPriceFormatter.ctaPriceLabel(
        amountPaise: 39900,
        period: 'monthly',
      ),
      '₹399/month',
    );
    expect(
      SubscriptionPriceFormatter.ctaPriceLabel(
        amountPaise: 399900,
        period: 'yearly',
      ),
      '₹3,999/year',
    );
  });

  test('zero or missing amount falls back to period catalog price', () {
    expect(
      SubscriptionPriceFormatter.ctaPriceLabel(
        amountPaise: 0,
        period: 'monthly',
      ),
      '₹399/month',
    );
    expect(SubscriptionPriceFormatter.ctaPriceLabel(), '₹3,999/year');
  });
}

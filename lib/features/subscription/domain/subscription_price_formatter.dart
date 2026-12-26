import 'package:intl/intl.dart';

abstract final class SubscriptionPriceFormatter {
  static final NumberFormat _inr = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static String formatInrFromPaise(int amountPaise) {
    return _inr.format(amountPaise / 100);
  }

  static String periodSuffix(String period) {
    return switch (period.toLowerCase()) {
      'yearly' => '/year',
      'monthly' => '/month',
      'weekly' => '/week',
      _ => '',
    };
  }
}

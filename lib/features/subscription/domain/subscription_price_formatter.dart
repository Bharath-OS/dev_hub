import 'package:intl/intl.dart';

abstract final class SubscriptionPriceFormatter {
  /// Catalog fallbacks when Razorpay plans have not loaded yet (paise).
  static const int fallbackMonthlyPaise = 39900;
  static const int fallbackYearlyPaise = 399900;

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

  /// CTA label amount+period; never empty. Prefers [amountPaise]/[period],
  /// else catalog fallback for that period (monthly ₹399 / yearly ₹3,999).
  static String ctaPriceLabel({int? amountPaise, String? period}) {
    final resolvedPeriod = (period == null || period.isEmpty)
        ? 'yearly'
        : period.toLowerCase();
    final missingAmount = amountPaise == null || amountPaise <= 0;
    final paise = missingAmount
        ? (resolvedPeriod == 'monthly'
              ? fallbackMonthlyPaise
              : fallbackYearlyPaise)
        : amountPaise;
    final suffix = periodSuffix(resolvedPeriod);
    final resolvedSuffix = suffix.isEmpty ? '/year' : suffix;
    return '${formatInrFromPaise(paise)}$resolvedSuffix';
  }
}

abstract final class SubscriptionSavingsCalculator {
  static int? yearlySavingsPercent({
    required int monthlyAmountPaise,
    required int yearlyAmountPaise,
  }) {
    if (monthlyAmountPaise <= 0 || yearlyAmountPaise <= 0) return null;
    final yearlyAtMonthlyRate = monthlyAmountPaise * 12;
    if (yearlyAtMonthlyRate <= yearlyAmountPaise) return null;
    final saved = yearlyAtMonthlyRate - yearlyAmountPaise;
    return ((saved * 100) / yearlyAtMonthlyRate).round();
  }
}

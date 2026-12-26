class RazorpayCatalogPlan {
  final String id;
  final String name;
  final String description;
  final int amountPaise;
  final String currency;
  final String period;
  final int interval;

  const RazorpayCatalogPlan({
    required this.id,
    required this.name,
    required this.description,
    required this.amountPaise,
    required this.currency,
    required this.period,
    required this.interval,
  });

  bool get isYearly => period.toLowerCase() == 'yearly';

  bool get isMonthly => period.toLowerCase() == 'monthly';

  factory RazorpayCatalogPlan.fromMap(Map<String, dynamic> map) {
    return RazorpayCatalogPlan(
      id: (map['id'] as String?)?.trim() ?? '',
      name: (map['name'] as String?)?.trim() ?? '',
      description: (map['description'] as String?)?.trim() ?? '',
      amountPaise: (map['amount'] as num?)?.toInt() ?? 0,
      currency: (map['currency'] as String?)?.trim() ?? 'INR',
      period: (map['period'] as String?)?.trim() ?? '',
      interval: (map['interval'] as num?)?.toInt() ?? 1,
    );
  }
}

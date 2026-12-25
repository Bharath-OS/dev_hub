enum SubscriptionPlan { free, pro }

extension SubscriptionPlanX on SubscriptionPlan {
  String get wireValue => name;

  static SubscriptionPlan fromWire(String? raw) {
    return switch ((raw ?? '').trim().toLowerCase()) {
      'pro' => SubscriptionPlan.pro,
      _ => SubscriptionPlan.free,
    };
  }

  bool get isPro => this == SubscriptionPlan.pro;
}

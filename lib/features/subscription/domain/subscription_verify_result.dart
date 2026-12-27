class SubscriptionVerifyResult {
  final String plan;
  final String status;

  const SubscriptionVerifyResult({required this.plan, required this.status});

  bool get isProActive => plan == 'pro' && status == 'active';

  factory SubscriptionVerifyResult.fromMap(Map<String, dynamic> map) {
    return SubscriptionVerifyResult(
      plan: (map['plan'] as String?)?.trim().isNotEmpty == true
          ? (map['plan'] as String).trim()
          : 'free',
      status: (map['status'] as String?)?.trim().isNotEmpty == true
          ? (map['status'] as String).trim()
          : 'pending',
    );
  }
}

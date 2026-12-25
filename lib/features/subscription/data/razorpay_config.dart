abstract final class RazorpayConfig {
  static const keyId = String.fromEnvironment(
    'RAZORPAY_KEY_ID',
    defaultValue: '',
  );

  static bool get isConfigured => keyId.trim().isNotEmpty;
}

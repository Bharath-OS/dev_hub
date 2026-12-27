/// Optional client fallback for Razorpay checkout key id.
///
/// Production apps should rely on `keyId` from `create_razorpay_subscription`.
/// `--dart-define=RAZORPAY_KEY_ID=…` is only used when the server omits keyId.
abstract final class RazorpayConfig {
  static const keyId = String.fromEnvironment(
    'RAZORPAY_KEY_ID',
    defaultValue: '',
  );

  /// True when a dart-define fallback key is present (not required for checkout).
  static bool get isConfigured => keyId.trim().isNotEmpty;
}

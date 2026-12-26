import 'package:dev_hub/features/subscription/data/razorpay_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('RazorpayConfig reports not configured when key id is empty in tests', () {
    expect(RazorpayConfig.isConfigured, isFalse);
    expect(RazorpayConfig.keyId, isEmpty);
  });
}

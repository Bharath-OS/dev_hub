import 'package:dev_hub/features/subscription/data/razorpay_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('isConfigured is false when key id is empty', () {
    expect(RazorpayConfig.keyId.isEmpty, isTrue);
    expect(RazorpayConfig.isConfigured, isFalse);
  });
}
import 'package:dev_hub/features/subscription/data/razorpay_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('dart-define key id is optional and may be empty in tests', () {
    expect(RazorpayConfig.keyId.isEmpty, isTrue);
    expect(RazorpayConfig.isConfigured, isFalse);
  });
}

import 'package:dev_hub/features/subscription/domain/razorpay_checkout_options.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('subscription checkout omits amount and includes recurring + contact', () {
    final options = RazorpayCheckoutOptions.forSubscription(
      keyId: 'rzp_test',
      subscriptionId: 'sub_123',
      customerName: 'Ada',
      customerEmail: 'ada@example.com',
      customerContact: '+919876543210',
      description: 'DevHub Pro yearly',
    );

    expect(options['key'], 'rzp_test');
    expect(options['subscription_id'], 'sub_123');
    expect(options['recurring'], isTrue);
    expect(options.containsKey('amount'), isFalse);
    expect(options.containsKey('order_id'), isFalse);
    expect(options.containsKey('currency'), isFalse);
    final prefill = options['prefill'] as Map;
    expect(prefill['contact'], '+919876543210');
    expect(prefill['email'], 'ada@example.com');
  });
}
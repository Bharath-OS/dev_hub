import 'package:dev_hub/features/subscription/domain/razorpay_checkout_options.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RazorpayCheckoutOptions.forSubscription', () {
    test(
      'includes subscription fields and omits recurring, amount, order_id',
      () {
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
        expect(options['name'], 'DevHub Pro');
        expect(options['description'], 'DevHub Pro yearly');
        expect(options.containsKey('recurring'), isFalse);
        expect(options.containsKey('amount'), isFalse);
        expect(options.containsKey('order_id'), isFalse);
        expect(options.containsKey('currency'), isFalse);

        final prefill = options['prefill'] as Map;
        expect(prefill['name'], 'Ada');
        expect(prefill['email'], 'ada@example.com');
        expect(prefill['contact'], '+919876543210');
      },
    );

    test('omits empty prefill fields instead of sending empty strings', () {
      final options = RazorpayCheckoutOptions.forSubscription(
        keyId: 'rzp_test',
        subscriptionId: 'sub_123',
        customerName: 'Ada',
        customerEmail: '',
        customerContact: '+919876543210',
        description: 'DevHub Pro',
      );

      final prefill = options['prefill'] as Map;
      expect(prefill.containsKey('email'), isFalse);
      expect(prefill['name'], 'Ada');
      expect(prefill['contact'], '+919876543210');
    });

    test('omits prefill when every field is empty', () {
      final options = RazorpayCheckoutOptions.forSubscription(
        keyId: 'rzp_test',
        subscriptionId: 'sub_123',
        customerName: '',
        customerEmail: '   ',
        customerContact: '',
        description: 'DevHub Pro',
      );

      expect(options.containsKey('prefill'), isFalse);
    });

    test('normalizes 10-digit Indian contact to +91XXXXXXXXXX', () {
      final options = RazorpayCheckoutOptions.forSubscription(
        keyId: 'rzp_test',
        subscriptionId: 'sub_123',
        customerName: 'Ada',
        customerEmail: 'ada@example.com',
        customerContact: '9876543210',
        description: 'DevHub Pro',
      );

      final prefill = options['prefill'] as Map;
      expect(prefill['contact'], '+919876543210');
    });

    test('omits contact when it cannot be normalized', () {
      final options = RazorpayCheckoutOptions.forSubscription(
        keyId: 'rzp_test',
        subscriptionId: 'sub_123',
        customerName: 'Ada',
        customerEmail: 'ada@example.com',
        customerContact: '12345',
        description: 'DevHub Pro',
      );

      final prefill = options['prefill'] as Map;
      expect(prefill.containsKey('contact'), isFalse);
      expect(prefill['email'], 'ada@example.com');
    });
  });
}

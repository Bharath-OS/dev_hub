import 'package:dev_hub/features/subscription/domain/razorpay_payment_gateway.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

/// Mirrors extraction used in [RazorpayPaymentGatewayImpl] mobile success handler.
RazorpayCheckoutResult checkoutResultFromSuccess(dynamic response) {
  String? paymentId;
  String? subscriptionId;
  String? signature;
  if (response is PaymentSuccessResponse) {
    paymentId = response.paymentId;
    signature = response.signature;
    final raw = response.data?['razorpay_subscription_id'];
    if (raw is String && raw.trim().isNotEmpty) {
      subscriptionId = raw.trim();
    }
  } else if (response is Map) {
    paymentId = response['razorpay_payment_id']?.toString();
    signature = response['razorpay_signature']?.toString();
    subscriptionId = response['razorpay_subscription_id']?.toString();
  }
  return RazorpayCheckoutResult(
    outcome: RazorpayCheckoutOutcome.success,
    paymentId: paymentId,
    subscriptionId: subscriptionId,
    signature: signature,
  );
}

void main() {
  test(
    'extracts payment, subscription, and signature from PaymentSuccessResponse',
    () {
      final response = PaymentSuccessResponse.fromMap({
        'razorpay_payment_id': 'pay_abc',
        'razorpay_subscription_id': 'sub_xyz',
        'razorpay_signature': 'sig_123',
      });

      final result = checkoutResultFromSuccess(response);
      expect(result.paymentId, 'pay_abc');
      expect(result.subscriptionId, 'sub_xyz');
      expect(result.signature, 'sig_123');
    },
  );

  test('extracts ids from raw map response', () {
    final result = checkoutResultFromSuccess({
      'razorpay_payment_id': 'pay_m',
      'razorpay_subscription_id': 'sub_m',
      'razorpay_signature': 'sig_m',
    });
    expect(result.paymentId, 'pay_m');
    expect(result.subscriptionId, 'sub_m');
    expect(result.signature, 'sig_m');
  });
}

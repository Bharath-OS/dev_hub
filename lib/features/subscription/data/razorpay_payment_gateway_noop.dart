import 'package:dev_hub/features/subscription/domain/payments_messages.dart';
import 'package:dev_hub/features/subscription/domain/razorpay_payment_gateway.dart';
import 'package:fpdart/fpdart.dart';

class NoOpRazorpayPaymentGateway implements RazorpayPaymentGateway {
  @override
  Future<Either<String, RazorpayCheckoutRequest>> prepareCheckout({
    required String planId,
    required String customerContact,
    String customerEmail = '',
  }) async {
    return left(kPaymentsUnavailableMessage);
  }

  @override
  Future<RazorpayCheckoutResult> openCheckout(
    RazorpayCheckoutRequest request,
  ) async {
    return const RazorpayCheckoutResult(
      outcome: RazorpayCheckoutOutcome.notConfigured,
      message: kPaymentsUnavailableMessage,
    );
  }
}

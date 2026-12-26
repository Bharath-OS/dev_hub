import 'package:dev_hub/features/subscription/domain/razorpay_payment_gateway.dart';
import 'package:fpdart/fpdart.dart';

class NoOpRazorpayPaymentGateway implements RazorpayPaymentGateway {
  @override
  Future<Either<String, RazorpayCheckoutRequest>> prepareCheckout({
    required String planId,
    required String customerContact,
  }) async {
    return left('Payments not configured yet');
  }

  @override
  Future<RazorpayCheckoutResult> openCheckout(
    RazorpayCheckoutRequest request,
  ) async {
    return const RazorpayCheckoutResult(
      outcome: RazorpayCheckoutOutcome.notConfigured,
      message: 'Payments not configured yet',
    );
  }
}

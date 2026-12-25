import 'package:fpdart/fpdart.dart';

class RazorpayCheckoutRequest {
  final String subscriptionId;
  final String keyId;
  final String customerName;
  final String customerEmail;

  const RazorpayCheckoutRequest({
    required this.subscriptionId,
    required this.keyId,
    required this.customerName,
    required this.customerEmail,
  });
}

enum RazorpayCheckoutOutcome {
  success,
  failure,
  pending,
  cancelled,
  notConfigured,
}

class RazorpayCheckoutResult {
  final RazorpayCheckoutOutcome outcome;
  final String? message;

  const RazorpayCheckoutResult({required this.outcome, this.message});
}

abstract interface class RazorpayPaymentGateway {
  Future<Either<String, RazorpayCheckoutRequest>> prepareCheckout();

  Future<RazorpayCheckoutResult> openCheckout(RazorpayCheckoutRequest request);
}

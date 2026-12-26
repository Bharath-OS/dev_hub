import 'package:fpdart/fpdart.dart';

class RazorpayCheckoutRequest {
  final String subscriptionId;
  final String keyId;
  final String planId;
  final String planDescription;
  final String customerName;
  final String customerEmail;
  final String customerContact;

  const RazorpayCheckoutRequest({
    required this.subscriptionId,
    required this.keyId,
    required this.planId,
    required this.planDescription,
    required this.customerName,
    required this.customerEmail,
    required this.customerContact,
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
  Future<Either<String, RazorpayCheckoutRequest>> prepareCheckout({
    required String planId,
    required String customerContact,
  });

  Future<RazorpayCheckoutResult> openCheckout(RazorpayCheckoutRequest request);
}

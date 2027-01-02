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
  final String? paymentId;
  final String? subscriptionId;
  final String? signature;

  const RazorpayCheckoutResult({
    required this.outcome,
    this.message,
    this.paymentId,
    this.subscriptionId,
    this.signature,
  });
}

abstract interface class RazorpayPaymentGateway {
  Future<Either<String, RazorpayCheckoutRequest>> prepareCheckout({
    required String planId,
    required String customerContact,
    String customerEmail = '',
  });

  Future<RazorpayCheckoutResult> openCheckout(RazorpayCheckoutRequest request);
}

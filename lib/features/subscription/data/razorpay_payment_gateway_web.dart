import 'dart:async';

import 'package:dev_hub/features/subscription/data/datasource/subscription_callable_datasource.dart';
import 'package:dev_hub/features/subscription/data/razorpay_checkout_prepare.dart';
import 'package:dev_hub/features/subscription/data/razorpay_web_js_checkout.dart';
import 'package:dev_hub/features/subscription/domain/payments_error_messages.dart';
import 'package:dev_hub/features/subscription/domain/razorpay_payment_gateway.dart';
import 'package:fpdart/fpdart.dart';

export 'razorpay_payment_gateway_noop.dart' show NoOpRazorpayPaymentGateway;

class RazorpayPaymentGatewayImpl implements RazorpayPaymentGateway {
  final SubscriptionCallableDatasource _callable;
  final RazorpayWebJsCheckout _checkoutJs;
  Completer<RazorpayCheckoutResult>? _checkoutCompleter;

  RazorpayPaymentGatewayImpl({
    SubscriptionCallableDatasource? callable,
    RazorpayWebJsCheckout? checkoutJs,
  }) : _callable = callable ?? SubscriptionCallableDatasource(),
       _checkoutJs = checkoutJs ?? RazorpayWebJsCheckout();

  void dispose() {}

  @override
  Future<Either<String, RazorpayCheckoutRequest>> prepareCheckout({
    required String planId,
    required String customerContact,
    String customerEmail = '',
  }) {
    return prepareRazorpayCheckout(
      _callable,
      planId: planId,
      customerContact: customerContact,
      customerEmail: customerEmail,
    );
  }

  @override
  Future<RazorpayCheckoutResult> openCheckout(
    RazorpayCheckoutRequest request,
  ) async {
    _checkoutCompleter = Completer<RazorpayCheckoutResult>();
    _checkoutJs.open(
      request: request,
      onSuccess: ({paymentId, subscriptionId, signature}) => _complete(
        RazorpayCheckoutResult(
          outcome: RazorpayCheckoutOutcome.success,
          message: 'Payment received. Verifying your subscription…',
          paymentId: paymentId,
          subscriptionId: subscriptionId,
          signature: signature,
        ),
      ),
      onError: (message) => _complete(
        RazorpayCheckoutResult(
          outcome: RazorpayCheckoutOutcome.failure,
          message: mapRazorpayGatewayError(rawMessage: message),
        ),
      ),
      onExternal: () => _complete(
        const RazorpayCheckoutResult(
          outcome: RazorpayCheckoutOutcome.pending,
          message: 'Complete payment in your wallet app.',
        ),
      ),
      onDismiss: () => _complete(
        const RazorpayCheckoutResult(
          outcome: RazorpayCheckoutOutcome.cancelled,
          message: 'Payment cancelled',
        ),
      ),
    );
    return _checkoutCompleter!.future;
  }

  void _complete(RazorpayCheckoutResult result) {
    if (_checkoutCompleter != null && !_checkoutCompleter!.isCompleted) {
      _checkoutCompleter!.complete(result);
    }
  }
}

import 'dart:async';

import 'package:dev_hub/features/subscription/data/datasource/subscription_callable_datasource.dart';
import 'package:dev_hub/features/subscription/data/razorpay_checkout_prepare.dart';
import 'package:dev_hub/features/subscription/domain/razorpay_checkout_options.dart';
import 'package:dev_hub/features/subscription/domain/razorpay_payment_gateway.dart';
import 'package:fpdart/fpdart.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

export 'razorpay_payment_gateway_noop.dart' show NoOpRazorpayPaymentGateway;

class RazorpayPaymentGatewayImpl implements RazorpayPaymentGateway {
  final SubscriptionCallableDatasource _callable;
  final Razorpay _razorpay;
  Completer<RazorpayCheckoutResult>? _checkoutCompleter;

  RazorpayPaymentGatewayImpl({
    SubscriptionCallableDatasource? callable,
    Razorpay? razorpay,
  }) : _callable = callable ?? SubscriptionCallableDatasource(),
       _razorpay = razorpay ?? Razorpay() {
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _onError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _onExternal);
  }

  void dispose() {
    _razorpay.clear();
  }

  @override
  Future<Either<String, RazorpayCheckoutRequest>> prepareCheckout({
    required String planId,
    required String customerContact,
  }) {
    return prepareRazorpayCheckout(
      _callable,
      planId: planId,
      customerContact: customerContact,
    );
  }

  @override
  Future<RazorpayCheckoutResult> openCheckout(
    RazorpayCheckoutRequest request,
  ) async {
    _checkoutCompleter = Completer<RazorpayCheckoutResult>();
    final options = RazorpayCheckoutOptions.forSubscription(
      keyId: request.keyId,
      subscriptionId: request.subscriptionId,
      customerName: request.customerName,
      customerEmail: request.customerEmail,
      customerContact: request.customerContact,
      description: request.planDescription,
    );
    _razorpay.open(options);
    return _checkoutCompleter!.future;
  }

  void _complete(RazorpayCheckoutResult result) {
    if (_checkoutCompleter != null && !_checkoutCompleter!.isCompleted) {
      _checkoutCompleter!.complete(result);
    }
  }

  void _onSuccess(dynamic response) {
    _complete(
      const RazorpayCheckoutResult(
        outcome: RazorpayCheckoutOutcome.success,
        message: 'Payment received. Your plan will update shortly.',
      ),
    );
  }

  void _onError(dynamic response) {
    if (response is PaymentFailureResponse) {
      final code = response.code;
      if (code == 2) {
        _complete(
          const RazorpayCheckoutResult(
            outcome: RazorpayCheckoutOutcome.cancelled,
            message: 'Payment cancelled',
          ),
        );
        return;
      }
      _complete(
        RazorpayCheckoutResult(
          outcome: RazorpayCheckoutOutcome.failure,
          message: response.message ?? 'Payment failed',
        ),
      );
      return;
    }
    _complete(
      const RazorpayCheckoutResult(
        outcome: RazorpayCheckoutOutcome.failure,
        message: 'Payment failed',
      ),
    );
  }

  void _onExternal(dynamic response) {
    _complete(
      const RazorpayCheckoutResult(
        outcome: RazorpayCheckoutOutcome.pending,
        message: 'Complete payment in your wallet app.',
      ),
    );
  }
}

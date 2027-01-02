import 'dart:async';

import 'package:dev_hub/features/subscription/data/datasource/subscription_callable_datasource.dart';
import 'package:dev_hub/features/subscription/data/razorpay_checkout_prepare.dart';
import 'package:dev_hub/features/subscription/domain/payments_error_messages.dart';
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
    _complete(
      RazorpayCheckoutResult(
        outcome: RazorpayCheckoutOutcome.success,
        message: 'Payment received. Verifying your subscription…',
        paymentId: paymentId,
        subscriptionId: subscriptionId,
        signature: signature,
      ),
    );
  }

  void _onError(dynamic response) {
    if (response is PaymentFailureResponse) {
      final code = response.code;
      final mapped = mapRazorpayGatewayError(
        code: code,
        rawMessage: response.message,
      );
      if (code == 2) {
        _complete(
          RazorpayCheckoutResult(
            outcome: RazorpayCheckoutOutcome.cancelled,
            message: mapped,
          ),
        );
        return;
      }
      _complete(
        RazorpayCheckoutResult(
          outcome: RazorpayCheckoutOutcome.failure,
          message: mapped,
        ),
      );
      return;
    }
    _complete(
      RazorpayCheckoutResult(
        outcome: RazorpayCheckoutOutcome.failure,
        message: mapRazorpayGatewayError(rawMessage: '$response'),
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

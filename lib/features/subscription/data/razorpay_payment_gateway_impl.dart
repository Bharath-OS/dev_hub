import 'dart:async';

import 'package:dev_hub/features/subscription/data/datasource/subscription_callable_datasource.dart';
import 'package:dev_hub/features/subscription/data/razorpay_config.dart';
import 'package:dev_hub/features/subscription/domain/razorpay_checkout_options.dart';
import 'package:dev_hub/features/subscription/domain/razorpay_payment_gateway.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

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
  }) async {
    if (!RazorpayConfig.isConfigured) {
      return left('Payments not configured yet');
    }
    try {
      final data = await _callable.createRazorpaySubscription(planId: planId);
      if (data['configured'] == false) {
        return left(
          (data['message'] as String?) ?? 'Payments not configured yet',
        );
      }
      final subscriptionId = (data['subscriptionId'] as String?)?.trim() ?? '';
      final keyId = (data['keyId'] as String?)?.trim() ?? RazorpayConfig.keyId;
      if (subscriptionId.isEmpty || keyId.isEmpty) {
        return left('Could not start checkout. Try again later.');
      }
      final user = FirebaseAuth.instance.currentUser;
      return right(
        RazorpayCheckoutRequest(
          subscriptionId: subscriptionId,
          keyId: keyId,
          planId: planId,
          planDescription: 'DevHub Pro subscription',
          customerName: user?.displayName ?? 'DevHub user',
          customerEmail: user?.email ?? '',
          customerContact: customerContact,
        ),
      );
    } on FirebaseFunctionsException catch (e) {
      if (e.code == 'failed-precondition') {
        return left(e.message ?? 'Payments not configured yet');
      }
      if (e.code == 'invalid-argument') {
        return left(e.message ?? 'Unknown subscription plan');
      }
      return left(e.message ?? 'Could not start payment');
    } catch (e) {
      return left('Could not start payment');
    }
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

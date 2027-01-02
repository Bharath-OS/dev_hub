import 'dart:async';

import 'package:dev_hub/features/subscription/data/datasource/subscription_callable_datasource.dart';
import 'package:dev_hub/features/subscription/domain/razorpay_catalog_plan.dart';
import 'package:dev_hub/features/subscription/domain/razorpay_payment_gateway.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockSubscriptionCallableDatasource extends Mock
    implements SubscriptionCallableDatasource {}

class FakeRazorpayPaymentGateway implements RazorpayPaymentGateway {
  FakeRazorpayPaymentGateway({
    this.prepareResult,
    this.checkoutResult = const RazorpayCheckoutResult(
      outcome: RazorpayCheckoutOutcome.success,
      message: 'Payment received. Verifying your subscription…',
      paymentId: 'pay_test',
      subscriptionId: 'sub_test',
      signature: 'sig_test',
    ),
  });

  Either<String, RazorpayCheckoutRequest>? prepareResult;
  RazorpayCheckoutResult checkoutResult;

  String? lastPlanId;
  String? lastContact;

  @override
  Future<Either<String, RazorpayCheckoutRequest>> prepareCheckout({
    required String planId,
    required String customerContact,
    String customerEmail = '',
  }) async {
    lastPlanId = planId;
    lastContact = customerContact;
    return prepareResult ??
        right(
          RazorpayCheckoutRequest(
            subscriptionId: 'sub_test',
            keyId: 'rzp_test',
            planId: planId,
            planDescription: 'Test plan',
            customerName: 'Tester',
            customerEmail: 'test@example.com',
            customerContact: customerContact,
          ),
        );
  }

  @override
  Future<RazorpayCheckoutResult> openCheckout(
    RazorpayCheckoutRequest request,
  ) async {
    return checkoutResult;
  }
}

const kTestMonthlyPlan = RazorpayCatalogPlan(
  id: 'plan_monthly',
  name: 'DevHub Pro Plan',
  description: '',
  amountPaise: 39900,
  currency: 'INR',
  period: 'monthly',
  interval: 1,
);

const kTestYearlyPlan = RazorpayCatalogPlan(
  id: 'plan_yearly',
  name: 'DevHub Yearly Pro Plan',
  description: '',
  amountPaise: 399900,
  currency: 'INR',
  period: 'yearly',
  interval: 1,
);

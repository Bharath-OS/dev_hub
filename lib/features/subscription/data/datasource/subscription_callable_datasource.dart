import 'package:cloud_functions/cloud_functions.dart';

class SubscriptionCallableDatasource {
  final FirebaseFunctions _functions;

  SubscriptionCallableDatasource({FirebaseFunctions? functions})
    : _functions = functions ?? FirebaseFunctions.instance;

  Future<Map<String, dynamic>> listSubscriptionPlans() async {
    final callable = _functions.httpsCallable('list_subscription_plans');
    final result = await callable.call<Map<String, dynamic>>({});
    return Map<String, dynamic>.from(result.data as Map);
  }

  Future<Map<String, dynamic>> createRazorpaySubscription({
    required String planId,
  }) async {
    final callable = _functions.httpsCallable('create_razorpay_subscription');
    final result = await callable.call<Map<String, dynamic>>({
      'planId': planId,
    });
    return Map<String, dynamic>.from(result.data as Map);
  }

  Future<Map<String, dynamic>> verifyRazorpaySubscription({
    String? razorpayPaymentId,
    String? razorpaySubscriptionId,
    String? razorpaySignature,
  }) async {
    final callable = _functions.httpsCallable('verify_razorpay_subscription');
    final payload = <String, dynamic>{};
    final paymentId = razorpayPaymentId?.trim();
    final subscriptionId = razorpaySubscriptionId?.trim();
    final signature = razorpaySignature?.trim();
    if (paymentId != null && paymentId.isNotEmpty) {
      payload['razorpay_payment_id'] = paymentId;
    }
    if (subscriptionId != null && subscriptionId.isNotEmpty) {
      payload['razorpay_subscription_id'] = subscriptionId;
    }
    if (signature != null && signature.isNotEmpty) {
      payload['razorpay_signature'] = signature;
    }
    final result = await callable.call<Map<String, dynamic>>(payload);
    return Map<String, dynamic>.from(result.data as Map);
  }

  Future<Map<String, dynamic>> refreshRazorpaySubscription() async {
    final callable = _functions.httpsCallable('refresh_razorpay_subscription');
    final result = await callable.call<Map<String, dynamic>>({});
    return Map<String, dynamic>.from(result.data as Map);
  }

  Future<Map<String, dynamic>> cancelRazorpaySubscription() async {
    final callable = _functions.httpsCallable('cancel_razorpay_subscription');
    final result = await callable.call<Map<String, dynamic>>({});
    return Map<String, dynamic>.from(result.data as Map);
  }

  Future<List<Map<String, dynamic>>> listRazorpayInvoices() async {
    final callable = _functions.httpsCallable('list_razorpay_invoices');
    final result = await callable.call<Map<String, dynamic>>({});
    final data = Map<String, dynamic>.from(result.data as Map);
    final raw = data['invoices'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList();
  }
}

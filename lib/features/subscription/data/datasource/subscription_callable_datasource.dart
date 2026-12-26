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
}

import 'package:cloud_functions/cloud_functions.dart';
import 'package:dev_hub/features/subscription/data/datasource/subscription_callable_datasource.dart';
import 'package:dev_hub/features/subscription/domain/payments_messages.dart';
import 'package:dev_hub/features/subscription/domain/razorpay_catalog_plan.dart';
import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart';

class SubscriptionPlansRepository {
  final SubscriptionCallableDatasource _datasource;

  SubscriptionPlansRepository({SubscriptionCallableDatasource? datasource})
    : _datasource = datasource ?? SubscriptionCallableDatasource();

  Future<Either<String, List<RazorpayCatalogPlan>>> fetchPlans() async {
    try {
      final data = await _datasource.listSubscriptionPlans();
      final rawPlans = data['plans'];
      if (rawPlans is! List) {
        return left('Could not load plans');
      }
      final plans = rawPlans
          .whereType<Map>()
          .map((e) => RazorpayCatalogPlan.fromMap(Map<String, dynamic>.from(e)))
          .where((p) => p.id.isNotEmpty)
          .toList();
      if (plans.isEmpty) {
        return left('No subscription plans available yet');
      }
      return right(plans);
    } on FirebaseFunctionsException catch (e) {
      if (e.code == 'failed-precondition') {
        if (kDebugMode) {
          debugPrint('Payments: ${e.message ?? 'failed-precondition'}');
        }
        return left(kPaymentsUnavailableMessage);
      }
      if (kDebugMode) {
        debugPrint(
          'Unmapped listSubscriptionPlans error (hidden from user): '
          '${e.code} ${e.message}',
        );
      }
      return left('Could not load plans');
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Unmapped listSubscriptionPlans error (hidden from user): $e');
      }
      return left('Could not load plans');
    }
  }
}

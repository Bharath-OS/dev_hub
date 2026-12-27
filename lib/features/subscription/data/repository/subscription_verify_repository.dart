import 'package:cloud_functions/cloud_functions.dart';
import 'package:dev_hub/features/subscription/data/datasource/subscription_callable_datasource.dart';
import 'package:dev_hub/features/subscription/domain/payments_messages.dart';
import 'package:dev_hub/features/subscription/domain/subscription_verify_result.dart';
import 'package:fpdart/fpdart.dart';

class SubscriptionVerifyRepository {
  final SubscriptionCallableDatasource _datasource;

  SubscriptionVerifyRepository({SubscriptionCallableDatasource? datasource})
    : _datasource = datasource ?? SubscriptionCallableDatasource();

  Future<Either<String, SubscriptionVerifyResult>> verify({
    String? razorpayPaymentId,
    String? razorpaySubscriptionId,
    String? razorpaySignature,
  }) async {
    try {
      final data = await _datasource.verifyRazorpaySubscription(
        razorpayPaymentId: razorpayPaymentId,
        razorpaySubscriptionId: razorpaySubscriptionId,
        razorpaySignature: razorpaySignature,
      );
      return right(SubscriptionVerifyResult.fromMap(data));
    } on FirebaseFunctionsException catch (e) {
      if (e.code == 'failed-precondition') {
        return left(kPaymentsUnavailableMessage);
      }
      return left(e.message ?? kVerifySubscriptionFailedMessage);
    } catch (_) {
      return left(kVerifySubscriptionFailedMessage);
    }
  }
}

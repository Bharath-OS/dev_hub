import 'package:dev_hub/features/subscription/data/customer_contact_local_store.dart';
import 'package:dev_hub/features/subscription/data/datasource/user_billing_firestore_datasource.dart';
import 'package:dev_hub/features/subscription/data/razorpay_config.dart';
import 'package:dev_hub/features/subscription/data/razorpay_payment_gateway_impl.dart';
import 'package:dev_hub/features/subscription/data/repository/subscription_plans_repository.dart';
import 'package:dev_hub/features/subscription/domain/razorpay_payment_gateway.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final userBillingDatasourceProvider = Provider<UserBillingFirestoreDatasource>(
  (ref) => UserBillingFirestoreDatasource(),
);

final subscriptionPlansRepositoryProvider =
    Provider<SubscriptionPlansRepository>(
      (ref) => SubscriptionPlansRepository(),
    );

final customerContactLocalStoreProvider = Provider<CustomerContactLocalStore>(
  (ref) => CustomerContactLocalStore(),
);

final userBillingSnapshotProvider = StreamProvider.autoDispose
    .family<UserBillingSnapshot, String>((ref, firebaseUid) {
      if (firebaseUid.isEmpty) {
        return Stream.value(UserBillingSnapshot.free());
      }
      return ref.watch(userBillingDatasourceProvider).watchBilling(firebaseUid);
    });

final razorpayPaymentGatewayProvider = Provider<RazorpayPaymentGateway>((ref) {
  final gateway = RazorpayConfig.isConfigured
      ? RazorpayPaymentGatewayImpl()
      : NoOpRazorpayPaymentGateway();
  if (gateway is RazorpayPaymentGatewayImpl) {
    ref.onDispose(() => gateway.dispose());
  }
  return gateway;
});

final isProUserProvider = Provider.autoDispose.family<bool, String>((ref, uid) {
  final billing = ref.watch(userBillingSnapshotProvider(uid));
  return billing.maybeWhen(
    data: (s) => s.plan == SubscriptionPlan.pro,
    orElse: () => false,
  );
});

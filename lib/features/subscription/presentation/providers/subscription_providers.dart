import 'package:dev_hub/features/subscription/data/customer_contact_local_store.dart';
import 'package:dev_hub/features/subscription/data/datasource/subscription_callable_datasource.dart';
import 'package:dev_hub/features/subscription/data/datasource/user_billing_firestore_datasource.dart';
import 'package:dev_hub/features/subscription/domain/billing_invoice.dart';
import 'package:dev_hub/features/subscription/domain/billing_management_state.dart';
import 'package:dev_hub/features/subscription/data/razorpay_payment_gateway_impl.dart';
import 'package:dev_hub/features/subscription/data/repository/subscription_plans_repository.dart';
import 'package:dev_hub/features/subscription/domain/razorpay_payment_gateway.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

export 'package:dev_hub/features/subscription/presentation/providers/subscription_verify_notifier.dart';

final userBillingDatasourceProvider = Provider<UserBillingFirestoreDatasource>(
  (ref) => UserBillingFirestoreDatasource(),
);

final subscriptionCallableDatasourceProvider =
    Provider<SubscriptionCallableDatasource>(
      (ref) => SubscriptionCallableDatasource(),
    );

/// Loads renewal dates and cancel eligibility from the server.
final billingManagementProvider = FutureProvider.autoDispose
    .family<BillingManagementState, String>((ref, uid) async {
      final snapshot = await ref.watch(userBillingSnapshotProvider(uid).future);
      final fallback = BillingManagementState.fromSnapshot(snapshot);
      if (uid.isEmpty ||
          snapshot.plan != SubscriptionPlan.pro ||
          snapshot.razorpaySubscriptionId == null ||
          snapshot.razorpaySubscriptionId!.isEmpty) {
        return fallback;
      }
      try {
        final data = await ref
            .read(subscriptionCallableDatasourceProvider)
            .refreshRazorpaySubscription();
        return BillingManagementState.fromMap(data);
      } catch (_) {
        // Keep Firestore dates. Cancel stays closed until the server says it is open.
        return fallback;
      }
    });

final billingInvoicesProvider = FutureProvider.autoDispose
    .family<List<BillingInvoice>, String>((ref, uid) async {
      if (uid.isEmpty) return const [];
      final rows = await ref
          .read(subscriptionCallableDatasourceProvider)
          .listRazorpayInvoices();
      return rows.map(BillingInvoice.fromMap).toList();
    });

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
  // Server returns keyId; client dart-define is only an optional fallback.
  final gateway = RazorpayPaymentGatewayImpl();
  ref.onDispose(() => gateway.dispose());
  return gateway;
});

final isProUserProvider = Provider.autoDispose.family<bool, String>((ref, uid) {
  final billing = ref.watch(userBillingSnapshotProvider(uid));
  return billing.maybeWhen(
    data: (s) => s.plan == SubscriptionPlan.pro,
    orElse: () => false,
  );
});

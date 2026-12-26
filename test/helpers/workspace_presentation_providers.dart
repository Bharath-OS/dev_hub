import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';
import 'package:dev_hub/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

ProviderScope workspacePresentationScope({
  required Widget child,
  String billingUid = '',
}) {
  return ProviderScope(
    overrides: [
      userBillingSnapshotProvider(
        billingUid,
      ).overrideWith((ref) => Stream.value(UserBillingSnapshot.free())),
    ],
    child: child,
  );
}

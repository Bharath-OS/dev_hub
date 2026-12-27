import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan_catalog.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';
import 'package:dev_hub/features/subscription/presentation/paywall/paywall_launcher.dart';
import 'package:dev_hub/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class SubscriptionSettingsScreen extends ConsumerWidget {
  const SubscriptionSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = context.read<AuthBloc>().state;
    final uid = auth is AuthenticatedState ? auth.user.id : '';
    final billing = ref.watch(userBillingSnapshotProvider(uid));
    final dateFormat = DateFormat.yMMMd();

    return Scaffold(
      backgroundColor: AppColors.pageOf(context),
      appBar: AppBar(
        title: const Text('Plan & billing'),
        backgroundColor: AppColors.cardOf(context),
      ),
      body: billing.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text(
            failureMessage(
              e,
              fallback: 'Could not load billing. Please try again.',
            ),
          ),
        ),
        data: (snapshot) {
          final planDetails = SubscriptionPlanCatalog.forPlan(snapshot.plan);
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  if (snapshot.plan != SubscriptionPlan.pro)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                      child: FilledButton.icon(
                        onPressed: () => PaywallLauncher.show(context),
                        icon: const Icon(Icons.workspace_premium),
                        label: const Text('Upgrade to Pro'),
                      ),
                    ),
                  Text(
                    'Current plan',
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.headingOf(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    tileColor: AppColors.cardOf(context),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: AppColors.borderOf(context)),
                    ),
                    title: Text(planDetails.title),
                    subtitle: Text(_statusLabel(snapshot)),
                    trailing: snapshot.plan == SubscriptionPlan.pro
                        ? null
                        : TextButton(
                            onPressed: () => PaywallLauncher.show(context),
                            child: const Text('Change plan'),
                          ),
                  ),
                  if (snapshot.plan == SubscriptionPlan.pro &&
                      auth is AuthenticatedState &&
                      auth.user.subscription?.period != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Billing: ${_periodLabel(auth.user.subscription!.period!)}',
                      style: AppTextStyles.caption,
                    ),
                  ],
                  if (snapshot.renewsAt != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Renews on ${dateFormat.format(snapshot.renewsAt!)}',
                      style: AppTextStyles.caption,
                    ),
                  ],
                  if (snapshot.cancelledAt != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Cancelled on ${dateFormat.format(snapshot.cancelledAt!)}. Access remains until the period ends.',
                      style: AppTextStyles.caption,
                    ),
                  ],
                  const SizedBox(height: 24),
                  Text(
                    'Workspaces you created: ${snapshot.workspacesCreatedCount}',
                    style: AppTextStyles.body,
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () => PaywallLauncher.show(context),
                    child: const Text('View plans & pricing'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _statusLabel(UserBillingSnapshot snapshot) {
    return switch (snapshot.status) {
      'active' => 'Active',
      'pending' => 'Payment pending',
      'cancelled' => 'Cancelled',
      'expired' => 'Expired',
      _ => snapshot.status,
    };
  }

  String _periodLabel(String period) {
    return switch (period.toLowerCase()) {
      'yearly' => 'Yearly Pro',
      'monthly' => 'Monthly Pro',
      _ => period,
    };
  }
}

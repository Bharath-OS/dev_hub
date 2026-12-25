import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan_catalog.dart';
import 'package:dev_hub/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:dev_hub/features/subscription/presentation/screens/upgrade_flow_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PlanComparisonScreen extends ConsumerWidget {
  final SubscriptionPlan currentPlan;

  const PlanComparisonScreen({super.key, required this.currentPlan});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: AppColors.pageOf(context),
      appBar: AppBar(
        title: const Text('Choose a plan'),
        backgroundColor: AppColors.cardOf(context),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          for (final plan in SubscriptionPlanCatalog.all) ...[
            _PlanCard(
              details: plan,
              isCurrent: plan.plan == currentPlan,
              onUpgrade:
                  plan.plan == SubscriptionPlan.pro &&
                      currentPlan != SubscriptionPlan.pro
                  ? () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => UpgradeFlowScreen(
                            gateway: ref.read(razorpayPaymentGatewayProvider),
                          ),
                        ),
                      );
                    }
                  : null,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Text(
            'Payments are optional until Razorpay keys are configured for your build.',
            style: AppTextStyles.caption.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final SubscriptionPlanDetails details;
  final bool isCurrent;
  final VoidCallback? onUpgrade;

  const _PlanCard({
    required this.details,
    required this.isCurrent,
    this.onUpgrade,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final priceLabel = details.monthlyPriceInr != null
        ? '₹${details.monthlyPriceInr}/month'
        : '₹0';
    final limitLabel = details.workspaceLimit != null
        ? 'Up to ${details.workspaceLimit} workspaces you create'
        : 'Unlimited workspaces';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCurrent ? AppColors.primary : AppColors.borderOf(context),
          width: isCurrent ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                details.title,
                style: AppTextStyles.title.copyWith(
                  color: AppColors.headingOf(context),
                ),
              ),
              const Spacer(),
              if (isCurrent)
                Chip(
                  label: const Text('Current'),
                  backgroundColor: theme.colorScheme.primaryContainer,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            priceLabel,
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(limitLabel, style: AppTextStyles.body),
          if (onUpgrade != null) ...[
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onUpgrade,
              child: const Text('Upgrade to Pro'),
            ),
          ],
        ],
      ),
    );
  }
}

import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/subscription/domain/pro_subscription_benefits.dart';
import 'package:dev_hub/features/subscription/domain/razorpay_catalog_plan.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan_catalog.dart';
import 'package:dev_hub/features/subscription/domain/subscription_price_formatter.dart';
import 'package:dev_hub/features/subscription/domain/subscription_savings_calculator.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

enum PaywallUiPhase {
  loadingPlans,
  ready,
  paying,
  verifying,
  activating,
  success,
  error,
  alreadySubscribed,
}

class PaywallContent extends StatelessWidget {
  final List<RazorpayCatalogPlan> plans;
  final String? selectedPlanId;
  final PaywallUiPhase phase;
  final String? statusMessage;
  final String? errorMessage;
  final String? phoneErrorText;
  final bool showPhoneField;
  final TextEditingController phoneController;
  final UserBillingSnapshot? existingProBilling;
  final VoidCallback onClose;
  final VoidCallback onRetryLoad;
  final VoidCallback onRestoreStatus;
  final VoidCallback? onRetryVerify;
  final ValueChanged<String> onPlanSelected;
  final VoidCallback onSubscribe;

  const PaywallContent({
    super.key,
    required this.plans,
    required this.selectedPlanId,
    required this.phase,
    required this.statusMessage,
    required this.errorMessage,
    this.phoneErrorText,
    required this.showPhoneField,
    required this.phoneController,
    this.existingProBilling,
    required this.onClose,
    required this.onRetryLoad,
    required this.onRestoreStatus,
    this.onRetryVerify,
    required this.onPlanSelected,
    required this.onSubscribe,
  });

  RazorpayCatalogPlan? get _selected {
    if (selectedPlanId == null) return null;
    for (final plan in plans) {
      if (plan.id == selectedPlanId) return plan;
    }
    return plans.isNotEmpty ? plans.first : null;
  }

  int? _yearlySavingsPercent() {
    final monthly = plans.where((p) => p.isMonthly).toList();
    final yearly = plans.where((p) => p.isYearly).toList();
    if (monthly.isEmpty || yearly.isEmpty) return null;
    return SubscriptionSavingsCalculator.yearlySavingsPercent(
      monthlyAmountPaise: monthly.first.amountPaise,
      yearlyAmountPaise: yearly.first.amountPaise,
    );
  }

  bool get _alreadyPro =>
      phase == PaywallUiPhase.alreadySubscribed && existingProBilling != null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected = _selected;
    final savings = _yearlySavingsPercent();
    final ctaPrice = SubscriptionPriceFormatter.ctaPriceLabel(
      amountPaise: selected?.amountPaise,
      period: selected?.period,
    );
    final loadingPlans = phase == PaywallUiPhase.loadingPlans;
    final busy =
        phase == PaywallUiPhase.paying ||
        phase == PaywallUiPhase.verifying ||
        phase == PaywallUiPhase.activating;
    final dateFormat = DateFormat.yMMMd();

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              8,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: busy ? null : onClose,
                      icon: Icon(Icons.close),
                      tooltip: 'Close',
                    ),
                    Expanded(
                      child: Text(
                        'Upgrade to Pro',
                        style: AppTextStyles.title.copyWith(
                          color: AppColors.headingOf(context),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Build without workspace limits',
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.headingOf(context),
                          ),
                        ),
                        SizedBox(height: 12),
                        for (final benefit
                            in ProSubscriptionBenefits.bullets) ...[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.check_circle_outline,
                                size: 20,
                                color: AppColors.accentOf(context),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  benefit,
                                  style: AppTextStyles.body.copyWith(
                                    color: AppColors.headingOf(context),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                        ],
                        SizedBox(height: 16),
                        if (phase == PaywallUiPhase.loadingPlans)
                          Padding(
                            padding: EdgeInsets.symmetric(vertical: 32),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                        if (_alreadyPro) ...[
                          Text(
                            'You are on Pro',
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.successOf(context),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            SubscriptionPlanCatalog.forPlan(
                              existingProBilling!.plan,
                            ).title,
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.headingOf(context),
                            ),
                          ),
                          if (existingProBilling!.renewsAt != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Renews on ${dateFormat.format(existingProBilling!.renewsAt!)}',
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.mutedOf(context),
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Text(
                            'Your subscription is active. You do not need to purchase again.',
                            style: AppTextStyles.caption.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        if (!_alreadyPro &&
                            plans.isEmpty &&
                            errorMessage != null)
                          Text(
                            errorMessage!,
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.errorOf(context),
                            ),
                          ),
                        if (!_alreadyPro)
                          for (final plan in plans) ...[
                            _PlanChoiceCard(
                              plan: plan,
                              selected: plan.id == selectedPlanId,
                              savingsPercent: plan.isYearly ? savings : null,
                              onTap: busy
                                  ? null
                                  : () => onPlanSelected(plan.id),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                          ],
                        if (!_alreadyPro && showPhoneField) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Mobile number (required for UPI Autopay & cards)',
                            style: AppTextStyles.caption.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          SizedBox(height: 8),
                          TextField(
                            key: Key('paywall-phone-field'),
                            controller: phoneController,
                            keyboardType: TextInputType.phone,
                            enabled: !busy,
                            decoration: InputDecoration(
                              hintText:
                                  'Country code included, e.g. +919876543210',
                              errorText: phoneErrorText,
                              errorStyle: AppTextStyles.caption.copyWith(
                                color: AppColors.errorOf(context),
                              ),
                            ),
                          ),
                        ],
                        if (statusMessage != null &&
                            statusMessage!.isNotEmpty) ...[
                          SizedBox(height: 16),
                          Text(
                            statusMessage!,
                            style: AppTextStyles.body.copyWith(
                              color: phase == PaywallUiPhase.success
                                  ? AppColors.successOf(context)
                                  : phase == PaywallUiPhase.error
                                  ? AppColors.errorOf(context)
                                  : AppColors.headingOf(context),
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Text(
                          'Cancel anytime from your Razorpay subscription. Charges recur until you cancel.',
                          style: AppTextStyles.caption.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (phase == PaywallUiPhase.activating ||
                    phase == PaywallUiPhase.verifying)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: LinearProgressIndicator(minHeight: 3),
                  ),
                FilledButton(
                  key: const Key('paywall-subscribe-cta'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryContainer,
                    foregroundColor: AppColors.white,
                    disabledBackgroundColor: AppColors.primaryContainer
                        .withValues(alpha: 0.72),
                    disabledForegroundColor: AppColors.white,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: _alreadyPro
                      ? onClose
                      : (busy || loadingPlans || selected == null
                            ? null
                            : onSubscribe),
                  child: busy
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.white,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Subscribe for $ctaPrice',
                              style: AppTextStyles.button.copyWith(
                                color: AppColors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        )
                      : Text(
                          phase == PaywallUiPhase.success || _alreadyPro
                              ? 'Done'
                              : 'Subscribe for $ctaPrice',
                          style: AppTextStyles.button.copyWith(
                            color: AppColors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
                if (phase == PaywallUiPhase.error && onRetryVerify != null)
                  TextButton(
                    key: const Key('paywall-retry-verify'),
                    onPressed: onRetryVerify,
                    child: const Text('Retry verification'),
                  ),
                if (!_alreadyPro)
                  TextButton(
                    onPressed: busy ? null : onRestoreStatus,
                    child: const Text('Restore / refresh status'),
                  ),
                if (errorMessage != null &&
                    plans.isEmpty &&
                    phase != PaywallUiPhase.loadingPlans)
                  TextButton(
                    onPressed: onRetryLoad,
                    child: const Text('Retry'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlanChoiceCard extends StatelessWidget {
  final RazorpayCatalogPlan plan;
  final bool selected;
  final int? savingsPercent;
  final VoidCallback? onTap;

  const _PlanChoiceCard({
    required this.plan,
    required this.selected,
    required this.savingsPercent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final price =
        '${SubscriptionPriceFormatter.formatInrFromPaise(plan.amountPaise)}${SubscriptionPriceFormatter.periodSuffix(plan.period)}';

    return Material(
      color: AppColors.cardOf(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? AppColors.accentOf(context) : AppColors.borderOf(context),
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          plan.name.replaceFirst('DevHub ', ''),
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.headingOf(context),
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          price,
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.headingOf(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: selected
                        ? AppColors.accentOf(context)
                        : AppColors.borderOf(context),
                  ),
                ],
              ),
              if (plan.isYearly && savingsPercent != null) ...[
                SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accentOf(context),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      savingsPercent! >= 1
                          ? 'Best value · Save $savingsPercent%'
                          : 'Best value',
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.onAccentOf(context),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

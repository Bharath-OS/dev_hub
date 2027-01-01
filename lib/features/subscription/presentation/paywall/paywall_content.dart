import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/subscription/domain/pro_subscription_benefits.dart';
import 'package:dev_hub/features/subscription/domain/razorpay_catalog_plan.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan_catalog.dart';
import 'package:dev_hub/features/subscription/domain/subscription_price_formatter.dart';
import 'package:dev_hub/features/subscription/domain/subscription_savings_calculator.dart';
import 'package:dev_hub/features/subscription/domain/billing_date_format.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';
import 'package:flutter_svg/flutter_svg.dart';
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

/// Figma Upgrade to Pro palette (node 268:683).
abstract final class _PaywallLook {
  static const Color ink = Color(0xFF0F172A);
  static const Color body = Color(0xFF475569);
  static const Color period = Color(0xFF334155);
  static const Color faint = Color(0xFF94A3B8);
  static const Color notice = Color(0xFF64748B);
  static const Color purple = Color(0xFF4B2AD4);
  static const Color iconWell = Color(0xCCEDE9FE);
  static const Color saveWell = Color(0xFFEDE9FE);
  static const Color card = Color(0xCCFFFFFF);
  static const Color monthlyCard = Color(0xBFFFFFFF);
  static const Color couponCard = Color(0xD9FFFFFF);
  static const Color monthlyBorder = Color(0xE6E2E8F0);
  static const Color radioOff = Color(0xFFCBD5E1);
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

  String _proPeriodLabel(UserBillingSnapshot billing) {
    final period = (billing.period ?? '').toLowerCase();
    return switch (period) {
      'yearly' => 'Yearly Pro',
      'monthly' => 'Monthly Pro',
      _ => SubscriptionPlanCatalog.forPlan(billing.plan).title,
    };
  }

  String _ctaLabel(RazorpayCatalogPlan? selected, bool loadingPlans) {
    if (_alreadyPro || phase == PaywallUiPhase.success) return 'Done';
    if (loadingPlans || selected == null) return 'Loading plans';
    final price = SubscriptionPriceFormatter.ctaPriceLabel(
      amountPaise: selected.amountPaise,
      period: selected.period,
    );
    return 'Subscribe for $price';
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    final savings = _yearlySavingsPercent();
    final loadingPlans = phase == PaywallUiPhase.loadingPlans;
    final busy =
        phase == PaywallUiPhase.paying ||
        phase == PaywallUiPhase.verifying ||
        phase == PaywallUiPhase.activating;
    final ctaLabel = _ctaLabel(selected, loadingPlans);
    final monthly = plans.where((p) => p.isMonthly).toList();

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment(-0.26, -1),
          end: Alignment(0.26, 1),
          colors: [Color(0xFFFFFFFF), Color(0xFFF7F5FF), Color(0xFFEFEBFD)],
          stops: [0, 0.45, 1],
        ),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 16, 20, 0),
                  child: SizedBox(
                    height: 40,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: busy ? null : onClose,
                        tooltip: 'Close',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 40,
                          height: 40,
                        ),
                        icon: const _PaywallSvg('assets/paywall/close.svg'),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _PaywallHero(),
                        const SizedBox(height: 28),
                        const _FeatureList(),
                        const SizedBox(height: 28),
                        if (loadingPlans)
                          const Padding(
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
                            _proPeriodLabel(existingProBilling!),
                            style: AppTextStyles.body.copyWith(
                              color: _PaywallLook.ink,
                            ),
                          ),
                          if (existingProBilling!.cancelAtPeriodEnd &&
                              existingProBilling!.accessUntil != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Pro ends on ${BillingDateFormat.day(existingProBilling!.accessUntil!)}',
                              style: AppTextStyles.caption.copyWith(
                                color: _PaywallLook.notice,
                              ),
                            ),
                          ] else if (existingProBilling!.renewsAt != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Renews on ${BillingDateFormat.day(existingProBilling!.renewsAt!)}',
                              style: AppTextStyles.caption.copyWith(
                                color: _PaywallLook.notice,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Text(
                            existingProBilling!.cancelAtPeriodEnd
                                ? 'Cancellation is scheduled. Pro stays until the paid period ends.'
                                : 'Your subscription is active. You do not need to purchase again.',
                            style: AppTextStyles.caption.copyWith(
                              color: _PaywallLook.body,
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
                        if (!_alreadyPro && !loadingPlans)
                          for (var i = 0; i < plans.length; i++) ...[
                            if (i > 0) const SizedBox(height: 14),
                            _PlanChoiceCard(
                              plan: plans[i],
                              selected: plans[i].id == selectedPlanId,
                              savingsPercent: plans[i].isYearly
                                  ? savings
                                  : null,
                              compareAtPaise:
                                  plans[i].isYearly && monthly.isNotEmpty
                                  ? monthly.first.amountPaise * 12
                                  : null,
                              onTap: busy
                                  ? null
                                  : () => onPlanSelected(plans[i].id),
                            ),
                          ],
                        if (!_alreadyPro && showPhoneField) ...[
                          const SizedBox(height: 16),
                          Text(
                            'Mobile number (required for UPI Autopay & cards)',
                            style: AppTextStyles.caption.copyWith(
                              color: _PaywallLook.body,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _RoundedField(
                            fieldKey: const Key('paywall-phone-field'),
                            controller: phoneController,
                            enabled: !busy,
                            keyboardType: TextInputType.phone,
                            hintText: '10-digit mobile number',
                            errorText: phoneErrorText,
                          ),
                        ],
                        if (!_alreadyPro) ...[
                          const SizedBox(height: 16),
                          const _CouponRow(),
                          const SizedBox(height: 14),
                          const _CancelNotice(),
                        ],
                        if (statusMessage != null &&
                            statusMessage!.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Text(
                            statusMessage!,
                            style: AppTextStyles.body.copyWith(
                              color: phase == PaywallUiPhase.success
                                  ? AppColors.successOf(context)
                                  : phase == PaywallUiPhase.error
                                  ? AppColors.errorOf(context)
                                  : _PaywallLook.ink,
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),
                        if (phase == PaywallUiPhase.activating ||
                            phase == PaywallUiPhase.verifying)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 12),
                            child: LinearProgressIndicator(minHeight: 3),
                          ),
                        _SubscribeButton(
                          label: ctaLabel,
                          busy: busy,
                          onPressed: _alreadyPro
                              ? onClose
                              : (busy || loadingPlans || selected == null
                                    ? null
                                    : onSubscribe),
                        ),
                        if (phase == PaywallUiPhase.error &&
                            onRetryVerify != null)
                          TextButton(
                            key: const Key('paywall-retry-verify'),
                            onPressed: onRetryVerify,
                            child: const Text('Retry verification'),
                          ),
                        if (!_alreadyPro)
                          TextButton(
                            onPressed: busy ? null : onRestoreStatus,
                            child: Text(
                              'Restore / refresh status',
                              style: AppTextStyles.bodyCompact.copyWith(
                                color: _PaywallLook.purple,
                                height: 21 / 14,
                              ),
                            ),
                          ),
                        if (errorMessage != null &&
                            plans.isEmpty &&
                            phase != PaywallUiPhase.loadingPlans)
                          TextButton(
                            onPressed: onRetryLoad,
                            child: const Text('Retry'),
                          ),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PaywallSvg extends StatelessWidget {
  final String asset;

  const _PaywallSvg(this.asset);

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(asset);
  }
}

class _PaywallHero extends StatelessWidget {
  const _PaywallHero();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 4),
        SizedBox(
          width: 64,
          height: 64,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF5B3DF5), Color(0xFF4322C7)],
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x404B2AD4),
                      offset: Offset(0, 10),
                      blurRadius: 15,
                      spreadRadius: -3,
                    ),
                    BoxShadow(
                      color: Color(0x404B2AD4),
                      offset: Offset(0, 4),
                      blurRadius: 6,
                      spreadRadius: -4,
                    ),
                  ],
                ),
                child: const SizedBox(
                  width: 64,
                  height: 64,
                  child: Center(child: _PaywallSvg('assets/paywall/crown.svg')),
                ),
              ),
              const Positioned(
                right: -20,
                top: -12,
                child: _PaywallSvg('assets/paywall/crown_rays.svg'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            clipBehavior: Clip.none,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Upgrade to ',
                  style: AppTextStyles.displayMobile.copyWith(
                    fontSize: 30,
                    height: 45 / 30,
                    letterSpacing: -0.75,
                    fontWeight: FontWeight.w700,
                    color: _PaywallLook.ink,
                  ),
                ),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Text(
                      'Pro',
                      style: AppTextStyles.displayMobile.copyWith(
                        fontSize: 30,
                        height: 45 / 30,
                        letterSpacing: -0.75,
                        fontWeight: FontWeight.w700,
                        color: _PaywallLook.purple,
                      ),
                    ),
                    const Positioned(
                      left: 0,
                      right: 0,
                      bottom: -4,
                      child: _PaywallSvg('assets/paywall/pro_underline.svg'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'Unlock the full power of DevHub',
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyCompact.copyWith(
            fontSize: 15,
            height: 22.5 / 15,
            color: _PaywallLook.body,
          ),
        ),
      ],
    );
  }
}

class _FeatureList extends StatelessWidget {
  const _FeatureList();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        children: [
          for (var i = 0; i < ProSubscriptionBenefits.items.length; i++) ...[
            if (i > 0) const SizedBox(height: 16),
            _FeatureRow(benefit: ProSubscriptionBenefits.items[i]),
          ],
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final ProSubscriptionBenefit benefit;

  const _FeatureRow({required this.benefit});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: _PaywallLook.iconWell,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: _PaywallSvg(benefit.iconAsset),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                benefit.title,
                style: AppTextStyles.bodyCompact.copyWith(
                  fontSize: 15,
                  height: 20.63 / 15,
                  fontWeight: FontWeight.w700,
                  color: _PaywallLook.ink,
                ),
              ),
              Text(
                benefit.detail,
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.w400,
                  height: 19.5 / 13,
                  color: _PaywallLook.body,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PlanChoiceCard extends StatelessWidget {
  final RazorpayCatalogPlan plan;
  final bool selected;
  final int? savingsPercent;
  final int? compareAtPaise;
  final VoidCallback? onTap;

  const _PlanChoiceCard({
    required this.plan,
    required this.selected,
    required this.savingsPercent,
    required this.compareAtPaise,
    required this.onTap,
  });

  String get _title {
    if (plan.isYearly) return 'Yearly Pro Plan';
    if (plan.isMonthly) return 'Pro Plan';
    return plan.name.replaceFirst('DevHub ', '');
  }

  @override
  Widget build(BuildContext context) {
    final amount = SubscriptionPriceFormatter.formatInrFromPaise(
      plan.amountPaise,
    );
    final suffix = SubscriptionPriceFormatter.periodSuffix(plan.period);
    final showCompare =
        plan.isYearly &&
        compareAtPaise != null &&
        compareAtPaise! > plan.amountPaise;

    return Padding(
      padding: EdgeInsets.only(top: plan.isYearly ? 14 : 0),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: plan.isYearly ? _PaywallLook.card : _PaywallLook.monthlyCard,
            elevation: 0,
            shadowColor: const Color(0x0D000000),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: selected
                    ? _PaywallLook.purple
                    : _PaywallLook.monthlyBorder,
                width: selected ? 2 : 1,
              ),
            ),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: EdgeInsets.all(selected ? 18 : 17),
                child: Stack(
                  children: [
                    if (plan.isYearly)
                      const Positioned(
                        right: 46,
                        bottom: -13,
                        child: _PaywallSvg(
                          'assets/paywall/yearly_watermark.svg',
                        ),
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _title,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: _PaywallLook.ink,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                crossAxisAlignment: WrapCrossAlignment.end,
                                spacing: 2,
                                children: [
                                  Text(
                                    amount,
                                    style: AppTextStyles.body.copyWith(
                                      fontSize: 22,
                                      height: 33 / 22,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.55,
                                      color: _PaywallLook.ink,
                                    ),
                                  ),
                                  Text(
                                    suffix,
                                    style: AppTextStyles.bodyCompact.copyWith(
                                      fontSize: 15,
                                      height: 22.5 / 15,
                                      color: _PaywallLook.period,
                                    ),
                                  ),
                                ],
                              ),
                              if (showCompare) ...[
                                const SizedBox(height: 2),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      '${SubscriptionPriceFormatter.formatInrFromPaise(compareAtPaise!)}/year',
                                      style: AppTextStyles.caption.copyWith(
                                        fontWeight: FontWeight.w400,
                                        height: 19.5 / 13,
                                        color: _PaywallLook.faint,
                                        decoration: TextDecoration.lineThrough,
                                      ),
                                    ),
                                    if (savingsPercent != null &&
                                        savingsPercent! >= 1)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _PaywallLook.saveWell,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: Text(
                                          'Save $savingsPercent%',
                                          style: AppTextStyles.caption.copyWith(
                                            fontSize: 12,
                                            height: 18 / 12,
                                            fontWeight: FontWeight.w700,
                                            color: _PaywallLook.purple,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        _PlanRadio(selected: selected),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (plan.isYearly)
            Positioned(
              right: 16,
              top: -14,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: _PaywallLook.purple,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0D000000),
                      offset: Offset(0, 1),
                      blurRadius: 1,
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const _PaywallSvg('assets/paywall/best_value_crown.svg'),
                      const SizedBox(width: 4),
                      Text(
                        'Best value',
                        style: AppTextStyles.caption.copyWith(
                          fontSize: 12,
                          height: 16 / 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PlanRadio extends StatelessWidget {
  final bool selected;

  const _PlanRadio({required this.selected});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? _PaywallLook.purple : _PaywallLook.radioOff,
          width: 2,
        ),
      ),
      alignment: Alignment.center,
      child: selected
          ? Container(
              width: 14,
              height: 14,
              decoration: const BoxDecoration(
                color: _PaywallLook.purple,
                shape: BoxShape.circle,
              ),
            )
          : null,
    );
  }
}

class _RoundedField extends StatelessWidget {
  final Key? fieldKey;
  final TextEditingController controller;
  final bool enabled;
  final TextInputType? keyboardType;
  final String hintText;
  final String? errorText;

  const _RoundedField({
    this.fieldKey,
    required this.controller,
    required this.enabled,
    this.keyboardType,
    required this.hintText,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: _PaywallLook.couponCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _PaywallLook.monthlyBorder),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D000000),
                offset: Offset(0, 1),
                blurRadius: 2,
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: TextField(
            key: fieldKey,
            controller: controller,
            enabled: enabled,
            keyboardType: keyboardType,
            style: AppTextStyles.bodyCompact.copyWith(color: _PaywallLook.ink),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: AppTextStyles.bodyCompact.copyWith(
                color: _PaywallLook.faint,
              ),
              errorText: errorText,
              errorStyle: AppTextStyles.caption.copyWith(
                color: AppColors.error,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              isDense: true,
            ),
          ),
        ),
      ],
    );
  }
}

class _CouponRow extends StatefulWidget {
  const _CouponRow();

  @override
  State<_CouponRow> createState() => _CouponRowState();
}

class _CouponRowState extends State<_CouponRow> {
  final _controller = TextEditingController();
  String? _message;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _apply() {
    final code = _controller.text.trim();
    setState(() {
      _message = code.isEmpty
          ? 'Enter a coupon code.'
          : 'Coupon codes are not available yet.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: _PaywallLook.couponCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _PaywallLook.monthlyBorder),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D000000),
                offset: Offset(0, 1),
                blurRadius: 2,
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(15, 7, 7, 7),
          child: Row(
            children: [
              const _PaywallSvg('assets/paywall/coupon_tag.svg'),
              Expanded(
                child: TextField(
                  key: const Key('paywall-coupon-field'),
                  controller: _controller,
                  style: AppTextStyles.bodyCompact.copyWith(
                    color: _PaywallLook.ink,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Enter coupon code',
                    hintStyle: AppTextStyles.bodyCompact.copyWith(
                      color: _PaywallLook.faint,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                ),
              ),
              Material(
                color: _PaywallLook.saveWell,
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  key: const Key('paywall-coupon-apply'),
                  onTap: _apply,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Text(
                      'Apply',
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.w700,
                        height: 19.5 / 13,
                        color: _PaywallLook.purple,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_message != null) ...[
          const SizedBox(height: 6),
          Text(
            _message!,
            style: AppTextStyles.caption.copyWith(color: _PaywallLook.notice),
          ),
        ],
      ],
    );
  }
}

class _CancelNotice extends StatelessWidget {
  const _CancelNotice();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: _PaywallSvg('assets/paywall/cancel_info.svg'),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Cancel anytime from Plan and Billing. Pro stays until the paid period ends.',
              style: AppTextStyles.caption.copyWith(
                fontSize: 12,
                height: 19.5 / 12,
                fontWeight: FontWeight.w400,
                color: _PaywallLook.notice,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubscribeButton extends StatelessWidget {
  final String label;
  final bool busy;
  final VoidCallback? onPressed;

  const _SubscribeButton({
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        boxShadow: enabled
            ? const [
                BoxShadow(
                  color: Color(0x404B2AD4),
                  offset: Offset(0, 4),
                  blurRadius: 6,
                  spreadRadius: -1,
                ),
                BoxShadow(
                  color: Color(0x404B2AD4),
                  offset: Offset(0, 2),
                  blurRadius: 4,
                  spreadRadius: -2,
                ),
              ]
            : null,
      ),
      child: FilledButton(
        key: const Key('paywall-subscribe-cta'),
        style: FilledButton.styleFrom(
          backgroundColor: _PaywallLook.purple,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _PaywallLook.purple.withValues(alpha: 0.72),
          disabledForegroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          shape: const StadiumBorder(),
          elevation: 0,
        ),
        onPressed: onPressed,
        child: busy
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.max,
                children: [
                  const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.button.copyWith(
                        fontSize: 16,
                        height: 24 / 16,
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              )
            : Text(
                label,
                textAlign: TextAlign.center,
                style: AppTextStyles.button.copyWith(
                  fontSize: 16,
                  height: 24 / 16,
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }
}

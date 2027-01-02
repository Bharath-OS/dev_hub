import 'package:dev_hub/core/auth/auth_session_user.dart';
import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/subscription/domain/billing_callable_message.dart';
import 'package:dev_hub/features/subscription/domain/billing_date_format.dart';
import 'package:dev_hub/features/subscription/domain/billing_management_state.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';
import 'package:dev_hub/features/subscription/presentation/paywall/paywall_launcher.dart';
import 'package:dev_hub/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:dev_hub/features/subscription/presentation/screens/billing_invoices_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class SubscriptionSettingsScreen extends ConsumerStatefulWidget {
  const SubscriptionSettingsScreen({super.key});

  @override
  ConsumerState<SubscriptionSettingsScreen> createState() =>
      _SubscriptionSettingsScreenState();
}

class _SubscriptionSettingsScreenState
    extends ConsumerState<SubscriptionSettingsScreen> {
  bool _cancelling = false;
  BillingManagementState? _appliedCancel;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    final uid = userFromAuthState(auth)?.id ?? '';
    final billing = ref.watch(userBillingSnapshotProvider(uid));
    final management = ref.watch(billingManagementProvider(uid));

    return Scaffold(
      backgroundColor: const Color(0xFFF7F6FC),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFAF9FE), Color(0xFFF4F2FB)],
          ),
        ),
        child: SafeArea(
          child: billing.when(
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
              if (uid.isEmpty) {
                return const Center(child: Text('Sign in to load billing.'));
              }
              final server = _appliedCancel ?? management.asData?.value;
              final refreshError = management.hasError
                  ? billingCallableMessage(
                      management.error!,
                      fallback: 'Could not refresh billing. Please try again.',
                    )
                  : null;
              return Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 448),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                    children: [
                      _Header(onBack: () => Navigator.of(context).maybePop()),
                      const SizedBox(height: 20),
                      const _SubscriptionIntro(),
                      const SizedBox(height: 20),
                      _PlanCard(snapshot: snapshot, server: server),
                      const SizedBox(height: 20),
                      _PrimaryButton(
                        onPressed: () => PaywallLauncher.show(context),
                      ),
                      const SizedBox(height: 20),
                      const Divider(height: 1, color: Color(0xCCE5E7EB)),
                      const SizedBox(height: 20),
                      const Text(
                        'Billing details',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          height: 28 / 18,
                          color: Color(0xFF111827),
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (refreshError != null) ...[
                        Text(
                          refreshError,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            color: Color(0xFFC81E1E),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      _RenewalCard(snapshot: snapshot, server: server),
                      const SizedBox(height: 12),
                      _InvoicesCard(onTap: () => _openInvoices(context)),
                      const SizedBox(height: 40),
                      ..._footer(context, uid, snapshot, server),
                      const SizedBox(height: 16),
                      const _LegalNotice(),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  List<Widget> _footer(
    BuildContext context,
    String uid,
    UserBillingSnapshot snapshot,
    BillingManagementState? server,
  ) {
    final isPro = snapshot.plan == SubscriptionPlan.pro;
    if (!isPro) return const [];

    final scheduled =
        snapshot.cancelAtPeriodEnd || (server?.cancelAtPeriodEnd ?? false);
    if (scheduled) {
      final ends = snapshot.accessUntil ?? server?.accessUntil;
      return [
        _StatusCard(
          title: 'Cancellation scheduled',
          body: ends == null
              ? 'Pro stays on until the end of the paid period. No partial refunds.'
              : 'Pro stays on until ${BillingDateFormat.day(ends)}. No partial refunds.',
        ),
      ];
    }

    final blocked = server?.cancelBlockedReason == 'start_day';
    final available = server?.cancelAvailableAt;
    final canCancel = server?.canCancel == true && !_cancelling;
    final body = blocked
        ? (available == null
              ? 'Cancel opens on the next billing day. Pro stays until the period ends. No partial refunds.'
              : 'Cancel opens on ${BillingDateFormat.day(available)}. Pro stays until the period ends. No partial refunds.')
        : "You'll keep Pro features until the end of your current billing period. No partial refunds.";

    return [
      _CancelCard(
        body: body,
        enabled: canCancel,
        busy: _cancelling,
        onCancel: canCancel ? () => _confirmCancel(context, uid) : null,
      ),
    ];
  }

  Future<void> _confirmCancel(BuildContext context, String uid) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Cancel subscription?'),
          content: const Text(
            'Pro stays on until the end of the paid period. There is no partial refund.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Keep Pro'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Cancel subscription'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !context.mounted) return;
    setState(() => _cancelling = true);
    try {
      final result = await ref
          .read(subscriptionCallableDatasourceProvider)
          .cancelRazorpaySubscription();
      final applied = BillingManagementState.fromMap(result);
      if (mounted) {
        setState(() => _appliedCancel = applied);
      }
      ref.invalidate(billingManagementProvider(uid));
      ref.invalidate(userBillingSnapshotProvider(uid));
      if (!context.mounted) return;
      final accessUntil = applied.accessUntil;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            accessUntil == null
                ? 'Cancellation scheduled. Pro stays until the paid period ends.'
                : 'Cancellation scheduled. Pro stays until ${BillingDateFormat.day(accessUntil)}.',
          ),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            billingCallableMessage(
              error,
              fallback: 'Could not cancel the subscription. Please try again.',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  void _openInvoices(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(AppRoutePaths.subscriptionInvoices);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const BillingInvoicesScreen()),
    );
  }
}

class _Header extends StatelessWidget {
  final VoidCallback onBack;

  const _Header({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            padding: const EdgeInsets.fromLTRB(0, 4, 4, 4),
            style: IconButton.styleFrom(
              minimumSize: const Size(28, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: SvgPicture.asset('assets/billing/back_arrow.svg'),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Plan & Billing',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 20,
                fontWeight: FontWeight.w700,
                height: 28 / 20,
                letterSpacing: -0.5,
                color: Color(0xFF111827),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubscriptionIntro extends StatelessWidget {
  const _SubscriptionIntro();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 68,
          height: 68,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                bottom: 0,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: const Color(0xFF3722D3),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0D000000),
                        offset: Offset(0, 1),
                        blurRadius: 1,
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: SvgPicture.asset('assets/billing/crown.svg'),
                ),
              ),
              Positioned(
                right: 0,
                top: 0,
                child: SvgPicture.asset('assets/billing/sparkle.svg'),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your Subscription',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  height: 25 / 20,
                  color: Color(0xFF111827),
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Manage your plan, billing and invoices',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  height: 20 / 14,
                  color: Color(0xFF4B5563),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  final UserBillingSnapshot snapshot;
  final BillingManagementState? server;

  const _PlanCard({required this.snapshot, required this.server});

  @override
  Widget build(BuildContext context) {
    final isPro = snapshot.plan == SubscriptionPlan.pro;
    final period = (server?.period ?? snapshot.period ?? '').toLowerCase();
    final title = isPro ? 'Pro' : 'Free';
    final subtitle = isPro
        ? switch (period) {
            'yearly' => 'Yearly Pro for DevHub',
            'monthly' => 'Monthly Pro for DevHub',
            _ => 'Pro access to DevHub',
          }
        : 'Basic access to DevHub';
    final statusLabel = switch (snapshot.status) {
      'active' => 'Active',
      'pending' => 'Pending',
      'cancelled' => 'Cancelled',
      'expired' => 'Expired',
      _ => snapshot.status,
    };
    final statusActive = snapshot.status == 'active';
    final statusCancelled =
        snapshot.status == 'cancelled' || snapshot.status == 'expired';
    final statusFill = statusActive
        ? const Color(0xFFDCFCE7)
        : statusCancelled
        ? const Color(0xFFFEE2E2)
        : const Color(0xFFFEF3C7);
    final statusDot = statusActive
        ? const Color(0xFF16A34A)
        : statusCancelled
        ? const Color(0xFFDC2626)
        : const Color(0xFFD97706);
    final statusInk = statusActive
        ? const Color(0xFF15803D)
        : statusCancelled
        ? const Color(0xFFB91C1C)
        : const Color(0xFF92400E);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(21, 25, 21, 21),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F3FF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF4328E8)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -9,
            bottom: -33,
            child: SvgPicture.asset('assets/billing/crown_watermark.svg'),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2DCFF),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'Current Plan',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            height: 16 / 12,
                            color: Color(0xFF3722D3),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusFill,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: statusDot,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          statusLabel,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            height: 16 / 12,
                            color: statusInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  height: 36 / 30,
                  letterSpacing: -0.75,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  height: 20 / 14,
                  color: Color(0xFF4B5563),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _PrimaryButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF3722D3),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 15,
            fontWeight: FontWeight.w700,
            height: 22.5 / 15,
          ),
        ),
        child: const Text('View plans and pricing'),
      ),
    );
  }
}

class _RenewalCard extends StatelessWidget {
  final UserBillingSnapshot snapshot;
  final BillingManagementState? server;

  const _RenewalCard({required this.snapshot, required this.server});

  @override
  Widget build(BuildContext context) {
    final isPro = snapshot.plan == SubscriptionPlan.pro;
    final scheduled =
        snapshot.cancelAtPeriodEnd || (server?.cancelAtPeriodEnd ?? false);
    final renewsAt = server?.renewsAt ?? snapshot.renewsAt;
    final accessUntil = snapshot.accessUntil ?? server?.accessUntil;

    final String value;
    final String caption;
    if (!isPro) {
      value = '—';
      caption = 'Upgrade to a Pro plan to set a renewal date';
    } else if (scheduled) {
      value = accessUntil == null ? '—' : BillingDateFormat.day(accessUntil);
      caption = 'Pro ends on this date. No further renewal.';
    } else if (renewsAt != null) {
      value = BillingDateFormat.day(renewsAt);
      caption = 'Next charge is on this date';
    } else {
      value = '—';
      caption = 'Renewal date is not available yet';
    }

    return _DetailCard(
      icon: 'assets/billing/calendar.svg',
      title: scheduled && isPro ? 'Pro access' : 'Next renewal',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (value == '—')
            SvgPicture.asset('assets/billing/renewal_dash.svg')
          else
            Text(
              value,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                height: 22 / 15,
                color: Color(0xFF111827),
              ),
            ),
          const SizedBox(height: 4),
          Text(
            caption,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              height: 19.5 / 13,
              color: Color(0xFF4B5563),
            ),
          ),
        ],
      ),
    );
  }
}

class _InvoicesCard extends StatelessWidget {
  final VoidCallback onTap;

  const _InvoicesCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      elevation: 0,
      shadowColor: const Color(0x0A000000),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const _IconBubble(asset: 'assets/billing/invoice.svg'),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Billing history & invoices',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        height: 22.5 / 15,
                        color: Color(0xFF111827),
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'View and download past invoices',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        height: 19.5 / 13,
                        color: Color(0xFF4B5563),
                      ),
                    ),
                  ],
                ),
              ),
              SvgPicture.asset('assets/billing/chevron.svg'),
            ],
          ),
        ),
      ),
    );
  }
}

class _CancelCard extends StatelessWidget {
  final String body;
  final bool enabled;
  final bool busy;
  final VoidCallback? onCancel;

  const _CancelCard({
    required this.body,
    required this.enabled,
    required this.busy,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFEECEB),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onCancel,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFFAD4D1)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Color(0xCCFFFFFF),
                  shape: BoxShape.circle,
                ),
                child: busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : SvgPicture.asset('assets/billing/cancel.svg'),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cancel subscription',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        height: 22.5 / 15,
                        color: enabled
                            ? const Color(0xFFC81E1E)
                            : const Color(0xFF9B1C1C),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      body,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        height: 17.875 / 13,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final String title;
  final String body;

  const _StatusCard({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xFFFEECEB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFAD4D1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFFC81E1E),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              height: 17.875 / 13,
              color: Color(0xFF1F2937),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegalNotice extends StatelessWidget {
  const _LegalNotice();

  @override
  Widget build(BuildContext context) {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: EdgeInsets.only(top: 2), child: _InfoIcon()),
        SizedBox(width: 10),
        Expanded(
          child: Text.rich(
            TextSpan(
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                height: 19.5 / 12,
                color: Color(0xFF374151),
              ),
              children: [
                TextSpan(
                  text:
                      'Charges are handled by Razorpay. By subscribing, you agree to our ',
                ),
                TextSpan(
                  text: 'Terms of Service',
                  style: TextStyle(color: Color(0xFF3722D3)),
                ),
                TextSpan(text: ' and '),
                TextSpan(
                  text: 'Refund Policy',
                  style: TextStyle(color: Color(0xFF3722D3)),
                ),
                TextSpan(text: '.'),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoIcon extends StatelessWidget {
  const _InfoIcon();

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset('assets/billing/info.svg');
  }
}

class _DetailCard extends StatelessWidget {
  final String icon;
  final String title;
  final Widget child;

  const _DetailCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            offset: Offset(0, 1),
            blurRadius: 3,
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IconBubble(asset: icon),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    height: 22.5 / 15,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 4),
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IconBubble extends StatelessWidget {
  final String asset;

  const _IconBubble({required this.asset});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Color(0xFFEEECFF),
        shape: BoxShape.circle,
      ),
      child: SvgPicture.asset(asset),
    );
  }
}

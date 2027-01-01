import 'package:dev_hub/core/auth/auth_session_user.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/subscription/domain/billing_callable_message.dart';
import 'package:flutter/foundation.dart';
import 'package:dev_hub/features/subscription/domain/billing_date_format.dart';
import 'package:dev_hub/features/subscription/domain/billing_invoice.dart';
import 'package:dev_hub/features/subscription/domain/subscription_price_formatter.dart';
import 'package:dev_hub/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

class BillingInvoicesScreen extends ConsumerWidget {
  const BillingInvoicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = context.watch<AuthBloc>().state;
    final uid = userFromAuthState(auth)?.id ?? '';
    final invoices = uid.isEmpty
        ? const AsyncValue<List<BillingInvoice>>.error(
            'Sign in to load invoices.',
            StackTrace.empty,
          )
        : ref.watch(billingInvoicesProvider(uid));

    return Scaffold(
      backgroundColor: const Color(0xFFF7F6FC),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: SvgPicture.asset('assets/billing/back_arrow.svg'),
                      ),
                      const Text(
                        'Invoices',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF111827),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: invoices.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (error, _) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          uid.isEmpty
                              ? 'Sign in to load invoices.'
                              : billingCallableMessage(
                                  error,
                                  fallback:
                                      'Could not load invoices. Please try again.',
                                ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    data: (rows) {
                      if (rows.isEmpty) {
                        return const Center(
                          child: Text(
                            'There are no invoices yet.',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 15,
                              color: Color(0xFF4B5563),
                            ),
                          ),
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                        itemCount: rows.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          return _InvoiceTile(invoice: rows[index]);
                        },
                      );
                    },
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

class _InvoiceTile extends StatelessWidget {
  final BillingInvoice invoice;

  const _InvoiceTile({required this.invoice});

  @override
  Widget build(BuildContext context) {
    final when = invoice.displayAt;
    final amount = invoice.currency.toUpperCase() == 'INR'
        ? SubscriptionPriceFormatter.formatInrFromPaise(invoice.amountPaise)
        : '${invoice.currency} ${(invoice.amountPaise / 100).toStringAsFixed(2)}';
    final url = invoice.shortUrl;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: url == null || url.isEmpty
            ? null
            : () async {
                final uri = Uri.tryParse(url);
                final opened =
                    uri != null &&
                    await launchUrl(
                      uri,
                      mode: kIsWeb
                          ? LaunchMode.platformDefault
                          : LaunchMode.externalApplication,
                    );
                if (!opened && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Could not open this invoice.'),
                    ),
                  );
                }
              },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      when == null
                          ? 'Date unavailable'
                          : BillingDateFormat.day(when),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      invoice.status.isEmpty ? 'Unknown' : invoice.status,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        color: Color(0xFF4B5563),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                amount,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF111827),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

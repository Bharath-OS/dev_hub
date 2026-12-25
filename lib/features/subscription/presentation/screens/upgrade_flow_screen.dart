import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/subscription/domain/razorpay_payment_gateway.dart';
import 'package:material_ui/material_ui.dart';

class UpgradeFlowScreen extends StatefulWidget {
  final RazorpayPaymentGateway gateway;

  const UpgradeFlowScreen({super.key, required this.gateway});

  @override
  State<UpgradeFlowScreen> createState() => _UpgradeFlowScreenState();
}

class _UpgradeFlowScreenState extends State<UpgradeFlowScreen> {
  bool _loading = false;
  String? _statusMessage;
  bool? _success;

  Future<void> _start() async {
    setState(() {
      _loading = true;
      _statusMessage = null;
      _success = null;
    });
    final prepared = await widget.gateway.prepareCheckout();
    await prepared.fold(
      (message) async {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _statusMessage = message;
          _success = false;
        });
      },
      (request) async {
        final result = await widget.gateway.openCheckout(request);
        if (!mounted) return;
        setState(() {
          _loading = false;
          _statusMessage = result.message;
          _success = result.outcome == RazorpayCheckoutOutcome.success;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageOf(context),
      appBar: AppBar(
        title: const Text('Upgrade to Pro'),
        backgroundColor: AppColors.cardOf(context),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Unlimited workspaces for ₹1,499/month. Cancel anytime from Razorpay.',
              style: AppTextStyles.body,
            ),
            const SizedBox(height: 24),
            if (_statusMessage != null)
              Text(
                _statusMessage!,
                style: AppTextStyles.body.copyWith(
                  color: _success == true
                      ? AppColors.success
                      : AppColors.headingOf(context),
                ),
              ),
            const Spacer(),
            FilledButton(
              onPressed: _loading ? null : _start,
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Continue to payment'),
            ),
          ],
        ),
      ),
    );
  }
}

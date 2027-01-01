import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/subscription/domain/customer_contact_normalizer.dart';
import 'package:dev_hub/features/subscription/domain/phone_country_codes.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

const _ink = Color(0xFF0F172A);
const _body = Color(0xFF475569);
const _purple = Color(0xFF4B2AD4);
const _border = Color(0xFFE2E8F0);
const _faint = Color(0xFF94A3B8);
const _error = Color(0xFFB42318);

/// Collects a mobile number when checkout has none saved on this device.
Future<String?> showPaywallPhoneDialog(BuildContext context) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (context) => const PaywallPhoneDialog(),
  );
}

class PaywallPhoneDialog extends StatefulWidget {
  const PaywallPhoneDialog({super.key});

  @override
  State<PaywallPhoneDialog> createState() => _PaywallPhoneDialogState();
}

class _PaywallPhoneDialogState extends State<PaywallPhoneDialog> {
  final _numberController = TextEditingController();
  PhoneCountryCode _country = PhoneCountryCodes.india;
  String? _errorText;

  @override
  void dispose() {
    _numberController.dispose();
    super.dispose();
  }

  void _submit() {
    final composed = PhoneCountryCodes.compose(
      country: _country,
      nationalNumber: _numberController.text,
    );
    final contact = CustomerContactNormalizer.normalize(composed ?? '');
    if (!CustomerContactNormalizer.isValid(contact)) {
      setState(() {
        _errorText = 'Enter a ${_country.nationalDigits}-digit mobile number.';
      });
      return;
    }
    Navigator.of(context).pop(contact);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.lg,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Mobile number',
                  style: AppTextStyles.title.copyWith(
                    color: _ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Razorpay needs this number for UPI Autopay and card payments. DevHub saves it only on this device, so you are not asked again.',
                  style: AppTextStyles.bodyCompact.copyWith(
                    color: _body,
                    height: 20 / 14,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Country code',
                  style: AppTextStyles.caption.copyWith(color: _body),
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<PhoneCountryCode>(
                  key: const Key('paywall-phone-country'),
                  initialValue: _country,
                  isExpanded: true,
                  decoration: _fieldDecoration(),
                  items: [
                    for (final country in PhoneCountryCodes.all)
                      DropdownMenuItem(
                        value: country,
                        child: Text(
                          country.label,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodyCompact.copyWith(
                            color: _ink,
                          ),
                        ),
                      ),
                  ],
                  onChanged: (country) {
                    if (country == null) return;
                    setState(() {
                      _country = country;
                      _errorText = null;
                    });
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Mobile number',
                  style: AppTextStyles.caption.copyWith(color: _body),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  key: const Key('paywall-phone-field'),
                  controller: _numberController,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  autofocus: true,
                  style: AppTextStyles.bodyCompact.copyWith(color: _ink),
                  decoration: _fieldDecoration(
                    hintText: '${_country.nationalDigits}-digit number',
                  ),
                  onChanged: (_) {
                    if (_errorText == null) return;
                    setState(() => _errorText = null);
                  },
                  onSubmitted: (_) => _submit(),
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _errorText!,
                    key: const Key('paywall-phone-error'),
                    style: AppTextStyles.caption.copyWith(color: _error),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(
                          'Cancel',
                          style: AppTextStyles.button.copyWith(color: _body),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: FilledButton(
                        key: const Key('paywall-phone-continue'),
                        style: FilledButton.styleFrom(
                          backgroundColor: _purple,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _submit,
                        child: const Text('Continue'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration({String? hintText}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: AppTextStyles.bodyCompact.copyWith(color: _faint),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _purple, width: 1.5),
      ),
    );
  }
}

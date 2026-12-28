import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_invite_delivery.dart';
import 'package:material_ui/material_ui.dart';

/// Visible invite email delivery state for a stakeholder row.
class StakeholderDeliveryStatusChip extends StatelessWidget {
  final StakeholderInviteDeliveryStatus status;
  final String? reason;

  const StakeholderDeliveryStatusChip({
    super.key,
    required this.status,
    this.reason,
  });

  @override
  Widget build(BuildContext context) {
    final (label, background, foreground, icon) = switch (status) {
      StakeholderInviteDeliveryStatus.sent => (
        'Sent',
        AppColors.successContainer,
        AppColors.onSuccessContainer,
        Icons.mark_email_read_outlined,
      ),
      StakeholderInviteDeliveryStatus.failed => (
        'Failed',
        AppColors.errorContainer,
        AppColors.onErrorContainer,
        Icons.error_outline_rounded,
      ),
      StakeholderInviteDeliveryStatus.pending => (
        'Pending',
        AppColors.secondaryContainer,
        AppColors.onSecondaryContainer,
        Icons.mark_email_unread_outlined,
      ),
      StakeholderInviteDeliveryStatus.sending ||
      StakeholderInviteDeliveryStatus.unknown => (
        'Sending',
        AppColors.infoContainer,
        AppColors.onInfoContainer,
        Icons.outgoing_mail,
      ),
    };

    return Tooltip(
      message: status == StakeholderInviteDeliveryStatus.failed
          ? (reason?.isNotEmpty == true
                ? reason!
                : 'Invite email could not be delivered')
          : label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: 4),
            Text(
              label,
              style: AppTextStyles.captionSmall.copyWith(color: foreground),
            ),
          ],
        ),
      ),
    );
  }
}

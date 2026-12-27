import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_invite_delivery.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';

/// How long a pending invite may show "Sending" when no delivery receipt exists
/// yet (functions/rules not deployed, or write still in flight).
const kStakeholderSendingGrace = Duration(minutes: 2);

/// Resolves the chip status for a stakeholder invite row.
///
/// Without a delivery receipt (functions/rules not deployed yet, or still in
/// flight): show [StakeholderInviteDeliveryStatus.sending] only within the
/// short grace window after invite/resend, then fall back to
/// [StakeholderInviteDeliveryStatus.pending] — never leave "Sending" forever.
/// With a receipt, show Sent / Failed (or Sending while the server is mid-send).
StakeholderInviteDeliveryStatus? resolveStakeholderDeliveryChipStatus({
  required StakeholderEntity stakeholder,
  StakeholderInviteDelivery? delivery,
  DateTime? now,
}) {
  if (delivery != null) {
    if (delivery.status == StakeholderInviteDeliveryStatus.unknown) {
      // Treat unreadable/unknown receipts like "no record" for chip purposes.
      return _statusWithoutDelivery(stakeholder, now);
    }
    if (delivery.status == StakeholderInviteDeliveryStatus.pending) {
      // Server never writes pending; normalize just in case.
      return StakeholderInviteDeliveryStatus.pending;
    }
    return delivery.status;
  }

  return _statusWithoutDelivery(stakeholder, now);
}

StakeholderInviteDeliveryStatus? _statusWithoutDelivery(
  StakeholderEntity stakeholder,
  DateTime? now,
) {
  if (stakeholder.status != StakeholderStatus.pending) return null;

  final anchor = stakeholder.lastNotifiedAt ?? stakeholder.invitedAt;
  final clock = now ?? DateTime.now();
  final age = clock.toUtc().difference(anchor.toUtc());
  if (age <= kStakeholderSendingGrace) {
    return StakeholderInviteDeliveryStatus.sending;
  }
  return StakeholderInviteDeliveryStatus.pending;
}

String deliveryFailureAnnouncementKey(StakeholderInviteDelivery delivery) {
  final updated = delivery.updatedAt?.toUtc().millisecondsSinceEpoch ?? 0;
  return '${delivery.stakeholderId}|$updated';
}

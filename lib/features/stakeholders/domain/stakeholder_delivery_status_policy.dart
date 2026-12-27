import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_invite_delivery.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';

/// How long a pending invite may show "Sending" when no delivery receipt exists
/// yet (or a stored `sending` record has not advanced).
const kStakeholderSendingGrace = Duration(minutes: 2);

/// Resolves the chip status for a stakeholder invite row.
///
/// Without a delivery receipt (functions/rules not deployed yet, or still in
/// flight): show [StakeholderInviteDeliveryStatus.sending] only within the
/// short grace window after invite/resend, then fall back to
/// [StakeholderInviteDeliveryStatus.pending] — never leave "Sending" forever.
/// With a receipt, show Sent / Failed. A stored `sending` older than the grace
/// window is treated as stale → Pending.
StakeholderInviteDeliveryStatus? resolveStakeholderDeliveryChipStatus({
  required StakeholderEntity stakeholder,
  StakeholderInviteDelivery? delivery,
  DateTime? now,
}) {
  final clock = now ?? DateTime.now();

  if (delivery != null) {
    if (delivery.status == StakeholderInviteDeliveryStatus.unknown) {
      return _statusWithoutDelivery(stakeholder, clock);
    }
    if (delivery.status == StakeholderInviteDeliveryStatus.pending) {
      return StakeholderInviteDeliveryStatus.pending;
    }
    if (delivery.status == StakeholderInviteDeliveryStatus.sending) {
      final updated = delivery.updatedAt;
      // No timestamp → treat as Pending (cannot prove we're still in flight).
      if (updated == null) {
        return StakeholderInviteDeliveryStatus.pending;
      }
      final age = clock.toUtc().difference(updated.toUtc());
      if (age > kStakeholderSendingGrace) {
        return StakeholderInviteDeliveryStatus.pending;
      }
      return StakeholderInviteDeliveryStatus.sending;
    }
    return delivery.status;
  }

  return _statusWithoutDelivery(stakeholder, clock);
}

StakeholderInviteDeliveryStatus? _statusWithoutDelivery(
  StakeholderEntity stakeholder,
  DateTime clock,
) {
  if (stakeholder.status != StakeholderStatus.pending) return null;

  final anchor = stakeholder.lastNotifiedAt ?? stakeholder.invitedAt;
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

/// Whether [stakeholder] is still inside the Sending grace window (for timers).
bool stakeholderNeedsSendingGraceTicker({
  required StakeholderEntity stakeholder,
  StakeholderInviteDelivery? delivery,
  DateTime? now,
}) {
  final status = resolveStakeholderDeliveryChipStatus(
    stakeholder: stakeholder,
    delivery: delivery,
    now: now,
  );
  return status == StakeholderInviteDeliveryStatus.sending;
}

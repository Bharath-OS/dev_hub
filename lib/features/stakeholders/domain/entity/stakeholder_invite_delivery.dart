/// Invite email delivery chip / receipt status.
///
/// [pending] is client-only: shown when a pending invite has no delivery
/// receipt yet (and is past the short "Sending" grace). It is never written
/// to Firestore.
enum StakeholderInviteDeliveryStatus { sending, sent, failed, pending, unknown }

class StakeholderInviteDelivery {
  final String stakeholderId;
  final StakeholderInviteDeliveryStatus status;
  final String? reason;
  final DateTime? updatedAt;
  final String? email;

  const StakeholderInviteDelivery({
    required this.stakeholderId,
    required this.status,
    this.reason,
    this.updatedAt,
    this.email,
  });

  bool get isFailed => status == StakeholderInviteDeliveryStatus.failed;

  static StakeholderInviteDeliveryStatus parseStatus(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'sending':
        return StakeholderInviteDeliveryStatus.sending;
      case 'sent':
        return StakeholderInviteDeliveryStatus.sent;
      case 'failed':
        return StakeholderInviteDeliveryStatus.failed;
      default:
        return StakeholderInviteDeliveryStatus.unknown;
    }
  }
}

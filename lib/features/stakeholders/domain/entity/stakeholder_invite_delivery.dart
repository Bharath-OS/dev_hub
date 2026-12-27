enum StakeholderInviteDeliveryStatus { sending, sent, failed, unknown }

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

enum StakeholderStatus {
  pending,
  accepted,
  rejected;

  String get firestoreValue => name;

  static StakeholderStatus fromFirestore(String? raw) {
    switch (raw?.trim().toLowerCase()) {
      case 'accepted':
        return StakeholderStatus.accepted;
      case 'rejected':
        return StakeholderStatus.rejected;
      case 'pending':
      default:
        return StakeholderStatus.pending;
    }
  }
}

import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_email.dart';

class StakeholderSelfInviteException implements Exception {
  const StakeholderSelfInviteException();

  @override
  String toString() => 'You cannot invite your own email as a stakeholder.';
}

class DuplicateStakeholderEmailsException implements Exception {
  final List<String> duplicateEmails;

  const DuplicateStakeholderEmailsException(this.duplicateEmails);

  @override
  String toString() =>
      'Already invited or active: ${duplicateEmails.join(', ')}';
}

/// Client-side invite rules before writing Firestore.
abstract final class StakeholderInviteValidation {
  StakeholderInviteValidation._();

  static List<String> findDuplicates({
    required List<String> normalizedEmails,
    required List<StakeholderEntity> existing,
  }) {
  final existingEmails = existing
      .map((s) => s.email.trim().toLowerCase())
      .toSet();
    return normalizedEmails
        .where((e) => existingEmails.contains(e))
        .toList(growable: false);
  }

  static void ensureInvitable({
    required List<String> normalizedEmails,
    required List<StakeholderEntity> existing,
    String? inviterEmail,
  }) {
    final inviter = inviterEmail?.trim().toLowerCase() ?? '';
    if (inviter.isNotEmpty &&
        normalizedEmails.any((e) => e == inviter)) {
      throw const StakeholderSelfInviteException();
    }

    final dupes = findDuplicates(
      normalizedEmails: normalizedEmails,
      existing: existing,
    );
    if (dupes.isNotEmpty) {
      throw DuplicateStakeholderEmailsException(dupes);
    }
  }
}
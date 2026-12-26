/// Maps Firestore / platform errors to short user-facing copy.
String friendlyStakeholderMutationError(
  Object error, {
  required String action,
}) {
  final lower = error.toString().toLowerCase();
  if (lower.contains('permission-denied') ||
      lower.contains('permission_denied')) {
    return 'You do not have permission to $action. '
        'Only workspace admins can manage stakeholder invites.';
  }
  return 'Could not $action: $error';
}

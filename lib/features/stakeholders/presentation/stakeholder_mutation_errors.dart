import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/core/errors/failures.dart';

/// Maps Firestore / platform errors to short user-facing copy.
String friendlyStakeholderMutationError(
  Object error, {
  required String action,
}) {
  final mapped = failureMessage(error);
  if (error is PermissionFailure ||
      mapped == PermissionFailure().message ||
      error.toString().toLowerCase().contains('permission')) {
    return 'You do not have permission to $action. '
        'Only workspace admins can manage stakeholder invites.';
  }
  if (mapped != 'Something went wrong. Please try again.') {
    return mapped;
  }
  return 'Could not $action. Please try again.';
}

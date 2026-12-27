/// Domain failure hierarchy. Prefer typed failures so presentation can map
/// them to short, user-facing copy without leaking raw exception text.
class Failure implements Exception {
  final String message;

  Failure([this.message = 'Unexpected error occurred']);

  @override
  String toString() => message;
}

class AuthFailure extends Failure {
  AuthFailure(super.message);
}

class LogFailure extends Failure {
  LogFailure(super.message);
}

class ProfileFailure extends Failure {
  ProfileFailure(super.message);
}

/// Raised when the GitHub collaborators endpoint reports that no change was
/// made because the user already has at least the requested permission level
/// (HTTP 204). Treated as a benign outcome rather than a hard failure.
class AlreadyHasAccessFailure extends Failure {
  AlreadyHasAccessFailure(super.message);
}

class NetworkFailure extends Failure {
  NetworkFailure([
    super.message =
        'You appear to be offline. Check your connection and try again.',
  ]);
}

/// Write timed out while offline; Firestore will sync the queued mutation.
class OfflineSyncFailure extends Failure {
  OfflineSyncFailure([
    super.message =
        "You're offline — the change will sync when you're back online",
  ]);
}

class PermissionFailure extends Failure {
  PermissionFailure([super.message = 'You do not have permission to do that.']);
}

class NotFoundFailure extends Failure {
  NotFoundFailure([
    super.message = 'That item could not be found. It may have been deleted.',
  ]);
}

class ServerFailure extends Failure {
  ServerFailure([
    super.message = 'Something went wrong on the server. Please try again.',
  ]);
}

class PaymentCancelledFailure extends Failure {
  PaymentCancelledFailure([super.message = 'Payment was cancelled.']);
}

class PaymentFailure extends Failure {
  PaymentFailure([super.message = 'Payment failed. Please try again.']);
}

class ValidationFailure extends Failure {
  ValidationFailure(super.message);
}

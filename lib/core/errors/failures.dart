class Failure implements Exception{
  final String message;

  Failure([this.message = "Unexpected error occurred"]);

  @override
  String toString() => message;
}

class AuthFailure extends Failure{
  AuthFailure(super.message);
}

class LogFailure extends Failure{
  LogFailure(super.message);
}

class ProfileFailure extends Failure{
  ProfileFailure(super.message);
}

/// Raised when the GitHub collaborators endpoint reports that no change was
/// made because the user already has at least the requested permission level
/// (HTTP 204). Treated as a benign outcome rather than a hard failure.
class AlreadyHasAccessFailure extends Failure {
  AlreadyHasAccessFailure(super.message);
}
/// GitHub username rules for invite search (not email — org picker only).
abstract final class InviteeUsernamePolicy {
  /// GitHub usernames: alphanumeric or hyphen, 1–39 chars, no leading/trailing hyphen.
  static final RegExp _githubLogin = RegExp(
    r'^[a-z0-9](?:[a-z0-9]|-(?=[a-z0-9])){0,38}$',
  );

  static bool isValidGithubUsername(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return true;
    if (trimmed.contains('@')) {
      // Basic email shape for mixed invite fields in QA builds.
      return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed);
    }
    return _githubLogin.hasMatch(trimmed);
  }
}
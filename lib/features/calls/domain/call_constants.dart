/// Shared call timing and UX constants.
abstract final class CallConstants {
  /// Outgoing ring duration before marking the call unanswered.
  static const Duration ringingTimeout = Duration(seconds: 45);
}

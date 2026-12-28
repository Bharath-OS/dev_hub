/// Shared call timing and UX constants.
abstract final class CallConstants {
  /// Outgoing / incoming ring duration before marking the call unanswered.
  static const Duration ringingTimeout = Duration(seconds: 45);

  /// 1:1 wait after a remote network drop before treating the call as ended.
  static const Duration remoteDropRejoinGrace = Duration(seconds: 15);
}

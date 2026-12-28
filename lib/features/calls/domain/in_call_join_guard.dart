/// Tracks in-call RTC join vs remote-end / local-cancel races.
///
/// Pure helper so widget tests and unit tests can assert the same rules the
/// screen uses without pumping full Riverpod trees for every branch.
class InCallJoinGuard {
  bool joinFinished = false;
  bool joinCancelled = false;
  bool listenLostAfterJoin = false;
  Object? endAfterJoin;

  /// Must run on every `_joinRtc` exit (including early Agora-not-configured).
  void markJoinFinished() => joinFinished = true;

  /// Local End tapped before join resolved.
  void markJoinCancelled() {
    if (!joinFinished) joinCancelled = true;
  }

  void markListenLostWhileJoining() {
    if (!joinFinished) listenLostAfterJoin = true;
  }

  void markRemoteEndWhileJoining(Object reason) {
    if (!joinFinished) endAfterJoin = reason;
  }

  /// After `controller.join` resolves: leave immediately if End was tapped.
  bool get shouldLeaveImmediatelyAfterJoin => joinCancelled;

  /// After join attempt finishes: close for listen loss / remote end.
  bool get shouldCloseForListenLost =>
      joinFinished && !joinCancelled && listenLostAfterJoin;

  bool get shouldCloseForRemoteEnd =>
      joinFinished &&
      !joinCancelled &&
      !listenLostAfterJoin &&
      endAfterJoin != null;
}

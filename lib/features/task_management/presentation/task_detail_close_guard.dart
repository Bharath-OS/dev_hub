/// Ensures Task Details only leaves the navigator once when delete success
/// and the live task stream both try to close the screen.
class TaskDetailCloseGuard {
  bool _closing = false;

  bool get isClosing => _closing;

  /// Returns true if this call performed the close.
  ///
  /// Prefer [pop] when the route is current and can pop. Fall back to
  /// [goFallback] only when there is no previous route (deep link). If the
  /// route is covered or mid-pop, do nothing — never [go] while another route
  /// is on top (that would wipe the stack).
  bool closeOnce({
    required bool mounted,
    required bool isCurrent,
    required bool canPop,
    required void Function() pop,
    required void Function() goFallback,
  }) {
    if (_closing || !mounted) return false;
    if (!canPop) {
      _closing = true;
      goFallback();
      return true;
    }
    if (!isCurrent) {
      // Covered by another route, or exit animation already running.
      return false;
    }
    _closing = true;
    pop();
    return true;
  }
}

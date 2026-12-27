/// Ensures Task Details only leaves the navigator once when delete success
/// and the live task stream both try to close the screen.
class TaskDetailCloseGuard {
  bool _closing = false;

  bool get isClosing => _closing;

  /// Returns true if this call performed the close.
  ///
  /// Prefer [pop] when the route is current and can pop; otherwise [goFallback]
  /// (e.g. deep-linked details with an empty stack, or when another route is
  /// covering this screen after delete).
  bool closeOnce({
    required bool mounted,
    required bool isCurrent,
    required bool canPop,
    required void Function() pop,
    required void Function() goFallback,
  }) {
    if (_closing || !mounted) return false;
    _closing = true;
    if (isCurrent && canPop) {
      pop();
    } else {
      goFallback();
    }
    return true;
  }
}

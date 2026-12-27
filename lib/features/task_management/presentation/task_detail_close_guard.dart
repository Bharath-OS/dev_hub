/// Ensures Task Details only leaves the navigator once when delete success
/// and the live task stream both try to pop.
class TaskDetailCloseGuard {
  bool _closing = false;

  bool get isClosing => _closing;

  /// Returns true if this call performed the close.
  bool closeOnce({
    required bool mounted,
    required bool isCurrent,
    required bool canPop,
    required void Function() pop,
  }) {
    if (_closing || !mounted || !isCurrent || !canPop) return false;
    _closing = true;
    pop();
    return true;
  }
}

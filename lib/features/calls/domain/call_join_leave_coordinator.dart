import 'dart:async';

/// Coordinates leave requests that arrive while an RTC join is still in flight.
///
/// Agora resets "left" when join starts. A leave during that window can mark
/// the engine left before `joinChannel` returns, so a second leave after join
/// becomes a no-op while the client remains in the channel. This coordinator
/// defers leave until join finishes, then requires a real leave.
///
/// If that deferred leave fails, [markLeaveFailed] completes the End caller's
/// future with the error so UI can show a friendly snackbar.
class CallJoinLeaveCoordinator {
  bool joining = false;
  bool left = false;
  bool leaveAfterJoin = false;
  Completer<void>? _deferredLeave;

  void beginJoin() {
    left = false;
    joining = true;
    leaveAfterJoin = false;
  }

  /// Call when join finishes (success or failure after beginJoin).
  /// Returns true when the caller must invoke leave now.
  bool endJoin() {
    joining = false;
    if (!leaveAfterJoin) return false;
    leaveAfterJoin = false;
    // Ensure leave proceeds even if a mid-join leave marked [left].
    left = false;
    return true;
  }

  /// When non-null, leave is deferred or already completed — do not leave now.
  /// When null, the caller should perform leave immediately.
  Future<void>? leaveOrDefer() {
    if (joining) {
      leaveAfterJoin = true;
      _deferredLeave ??= Completer<void>();
      return _deferredLeave!.future;
    }
    if (left) return Future<void>.value();
    return null;
  }

  void markLeaveComplete() {
    left = true;
    final pending = _deferredLeave;
    _deferredLeave = null;
    if (pending != null && !pending.isCompleted) {
      pending.complete();
    }
  }

  /// Completes a deferred End/leave await with [error] (channel may still be up).
  void markLeaveFailed(Object error, [StackTrace? stackTrace]) {
    left = true;
    final pending = _deferredLeave;
    _deferredLeave = null;
    if (pending != null && !pending.isCompleted) {
      pending.completeError(error, stackTrace);
    }
  }
}

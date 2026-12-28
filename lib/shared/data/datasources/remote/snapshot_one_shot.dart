import 'dart:async';

/// Emits a live snapshot stream, and a one-shot read if the listener stays silent.
///
/// Immediately after interactive sign-in, Firestore snapshot listeners can fail
/// to deliver a first event. A `get()` of the same query still returns, which
/// is why closing and reopening the app shows the data.
Stream<T> streamWithOneShotFallback<T>({
  required Stream<T> snapshots,
  required Future<T> Function() loadOnce,
  Duration retryDelay = const Duration(seconds: 1),
}) {
  late final StreamController<T> controller;
  StreamSubscription<T>? subscription;
  var snapshotSeen = false;

  Future<void> emitOneShot() async {
    for (var attempt = 0; attempt < 2; attempt++) {
      if (snapshotSeen || controller.isClosed) return;
      try {
        final value = await loadOnce();
        if (!snapshotSeen && !controller.isClosed) {
          controller.add(value);
        }
        return;
      } catch (_) {
        if (attempt == 0) {
          await Future<void>.delayed(retryDelay);
        }
      }
    }
  }

  controller = StreamController<T>(
    onListen: () {
      subscription = snapshots.listen(
        (value) {
          snapshotSeen = true;
          if (!controller.isClosed) controller.add(value);
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!controller.isClosed) controller.addError(error, stackTrace);
        },
      );
      unawaited(emitOneShot());
    },
    onCancel: () => subscription?.cancel(),
  );
  return controller.stream;
}

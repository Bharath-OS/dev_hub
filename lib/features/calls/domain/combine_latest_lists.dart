import 'dart:async';

/// Combine-latest for list streams: emit whenever **any** source emits.
///
/// Unlike [StreamZip], does not wait for every source to emit in lockstep.
/// Sources that have not emitted yet are treated as empty lists (seeded
/// combine-latest), so a single active stream still surfaces data immediately.
Stream<List<T>> combineLatestLists<T>(
  List<Stream<List<T>>> streams, {
  required List<T> Function(List<List<T>> lists) merge,
  void Function(Object error, StackTrace stackTrace)? onError,
}) {
  if (streams.isEmpty) {
    return Stream<List<T>>.value(merge(const []));
  }

  return Stream<List<T>>.multi((multi) {
    final latest = List<List<T>?>.filled(streams.length, null);
    final subs = <StreamSubscription<List<T>>>[];
    var closed = false;
    var doneCount = 0;

    void push() {
      if (closed) return;
      final lists = <List<T>>[
        for (final list in latest) list ?? const <Never>[],
      ];
      multi.add(merge(lists));
    }

    for (var i = 0; i < streams.length; i++) {
      final index = i;
      subs.add(
        streams[i].listen(
          (value) {
            latest[index] = value;
            push();
          },
          onError: (Object error, StackTrace stackTrace) {
            onError?.call(error, stackTrace);
            if (!closed) multi.addError(error, stackTrace);
          },
          onDone: () {
            doneCount++;
            if (doneCount >= streams.length && !closed) {
              closed = true;
              multi.close();
            }
          },
          cancelOnError: false,
        ),
      );
    }

    multi.onCancel = () async {
      closed = true;
      for (final sub in subs) {
        await sub.cancel();
      }
    };
  });
}

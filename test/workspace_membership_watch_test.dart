import 'dart:async';

import 'package:dev_hub/shared/data/datasources/remote/snapshot_one_shot.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('one-shot read unblocks a snapshot listener that never emits', () async {
    final silent = StreamController<String>();
    addTearDown(silent.close);

    final stream = streamWithOneShotFallback<String>(
      snapshots: silent.stream,
      loadOnce: () async => 'loaded',
    );

    final value = await stream.first.timeout(const Duration(seconds: 2));
    expect(value, 'loaded');
  });

  test('snapshot data wins when the listener emits first', () async {
    final snapshots = StreamController<String>();
    addTearDown(snapshots.close);
    final gate = Completer<String>();

    final stream = streamWithOneShotFallback<String>(
      snapshots: snapshots.stream,
      loadOnce: () => gate.future,
    );

    final first = stream.first;
    snapshots.add('live');
    final value = await first.timeout(const Duration(seconds: 2));
    expect(value, 'live');

    gate.complete('late');
    await Future<void>.delayed(Duration.zero);
  });
}

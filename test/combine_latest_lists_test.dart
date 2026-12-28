import 'dart:async';

import 'package:dev_hub/features/calls/domain/combine_latest_lists.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('emits when only one of two streams has values', () async {
    final a = StreamController<List<String>>();
    final b = StreamController<List<String>>();
    final out = <List<String>>[];
    final sub = combineLatestLists<String>(
      [a.stream, b.stream],
      merge: (lists) => lists.expand((e) => e).toList(),
    ).listen(out.add);

    a.add(['invitee-only']);
    await Future<void>.delayed(Duration.zero);

    expect(out, [
      ['invitee-only'],
    ]);

    await sub.cancel();
    await a.close();
    await b.close();
  });

  test('merges subsequent emissions from either stream', () async {
    final a = StreamController<List<String>>();
    final b = StreamController<List<String>>();
    final out = <List<String>>[];
    final sub = combineLatestLists<String>(
      [a.stream, b.stream],
      merge: (lists) => [...lists[0], ...lists[1]],
    ).listen(out.add);

    a.add(['a1']);
    await Future<void>.delayed(Duration.zero);
    b.add(['b1']);
    await Future<void>.delayed(Duration.zero);
    a.add(['a2']);
    await Future<void>.delayed(Duration.zero);

    expect(out, [
      ['a1'],
      ['a1', 'b1'],
      ['a2', 'b1'],
    ]);

    await sub.cancel();
    await a.close();
    await b.close();
  });

  test('forwards errors from either stream without waiting for the other', () async {
    final a = StreamController<List<String>>();
    final b = StreamController<List<String>>();
    Object? error;
    final sub = combineLatestLists<String>(
      [a.stream, b.stream],
      merge: (lists) => lists.expand((e) => e).toList(),
      onError: (e, _) => error = e,
    ).listen((_) {}, onError: (_) {});

    a.addError(StateError('left-failed'));
    await Future<void>.delayed(Duration.zero);

    expect(error, isA<StateError>());

    await sub.cancel();
    await a.close();
    await b.close();
  });
}

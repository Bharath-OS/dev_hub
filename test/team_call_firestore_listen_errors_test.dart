import 'dart:async';

import 'package:dev_hub/features/calls/data/datasource/team_call_firestore_datasource.dart';
import 'package:dev_hub/features/calls/data/models/team_call_model.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:flutter_test/flutter_test.dart';

TeamCallModel _ringing(String id) => TeamCallModel(
  id: id,
  workspaceId: 'ws',
  teamId: '1',
  channelName: 'ch',
  callerUid: 'caller',
  callerName: 'Caller',
  calleeUid: 'callee',
  calleeName: 'Callee',
  mediaType: CallMediaType.voice,
  status: TeamCallStatus.ringing,
  createdAt: DateTime.utc(2026, 6, 1),
);

void main() {
  test('mergeRingingStreams emits when only invitee stream has data', () async {
    final invitee = StreamController<List<TeamCallModel>>();
    final legacy = StreamController<List<TeamCallModel>>();
    final merged = TeamCallFirestoreDatasourceImpl.mergeRingingStreams([
      invitee.stream,
      legacy.stream,
    ]);

    final first = merged.first;
    invitee.add([_ringing('group-invitee')]);
    final list = await first.timeout(const Duration(seconds: 1));

    expect(list.map((c) => c.id), ['group-invitee']);

    await invitee.close();
    await legacy.close();
  });

  test('mergeRingingStreams forwards child stream errors to listeners', () async {
    final ok = StreamController<List<TeamCallModel>>();
    final bad = StreamController<List<TeamCallModel>>();
    Object? logged;
    final merged = TeamCallFirestoreDatasourceImpl.mergeRingingStreams(
      [ok.stream, bad.stream],
      onError: (error, _) => logged = error,
    );

    final errors = <Object>[];
    final sub = merged.listen((_) {}, onError: errors.add);

    ok.add([_ringing('a')]);
    bad.addError(StateError('permission-denied'));
    await Future<void>.delayed(Duration.zero);

    expect(logged, isA<StateError>());
    expect(errors.single, isA<StateError>());
    expect('${errors.single}', contains('permission-denied'));

    await sub.cancel();
    await ok.close();
    await bad.close();
  });

  test('mergeRingingStreams merges successful invitee + callee lists', () async {
    final a = StreamController<List<TeamCallModel>>();
    final b = StreamController<List<TeamCallModel>>();
    final merged = TeamCallFirestoreDatasourceImpl.mergeRingingStreams([
      a.stream,
      b.stream,
    ]);
    final both = merged.firstWhere(
      (list) =>
          list.any((c) => c.id == 'invitee') &&
          list.any((c) => c.id == 'legacy'),
    );

    a.add([_ringing('invitee')]);
    b.add([_ringing('legacy')]);
    final list = await both.timeout(const Duration(seconds: 1));
    expect(list.map((c) => c.id), containsAll(['invitee', 'legacy']));

    await a.close();
    await b.close();
  });
}

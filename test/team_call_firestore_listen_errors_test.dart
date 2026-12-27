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
    final a = Stream.value([_ringing('invitee')]);
    final b = Stream.value([_ringing('legacy')]);
    final merged = TeamCallFirestoreDatasourceImpl.mergeRingingStreams([a, b]);
    final list = await merged.first;
    expect(list.map((c) => c.id), containsAll(['invitee', 'legacy']));
  });
}

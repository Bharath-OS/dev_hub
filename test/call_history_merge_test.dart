import 'package:dev_hub/features/calls/domain/call_history_merge.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:flutter_test/flutter_test.dart';

TeamCallEntity _call({
  required String id,
  required DateTime createdAt,
  String workspaceId = 'ws',
  String teamId = '1',
}) {
  return TeamCallEntity(
    id: id,
    workspaceId: workspaceId,
    teamId: teamId,
    channelName: 'ch',
    callerUid: 'caller',
    callerName: 'Alice',
    calleeUid: 'callee',
    calleeName: 'Bob',
    mediaType: CallMediaType.voice,
    status: TeamCallStatus.ended,
    createdAt: createdAt,
    durationSeconds: 42,
  );
}

void main() {
  test('mergeCallHistories combines lists sorted newest first', () {
    final a = [
      _call(id: '1', createdAt: DateTime.utc(2026, 1, 1)),
      _call(id: '2', createdAt: DateTime.utc(2026, 1, 3)),
    ];
    final b = [
      _call(id: '3', createdAt: DateTime.utc(2026, 1, 2)),
    ];

    final merged = mergeCallHistories([a, b]);
    expect(merged.map((c) => c.id).toList(), ['2', '3', '1']);
  });

  test('mergeCallHistories dedupes same call id across teams', () {
    final older = _call(
      id: 'dup',
      createdAt: DateTime.utc(2026, 1, 1),
      teamId: '1',
    );
    final newer = _call(
      id: 'dup',
      createdAt: DateTime.utc(2026, 1, 5),
      teamId: '2',
    );

    final merged = mergeCallHistories([
      [older],
      [newer],
    ]);
    expect(merged, hasLength(1));
    expect(merged.single.createdAt, newer.createdAt);
  });

  test('mergeCallHistories respects limit', () {
    final list = List.generate(
      5,
      (i) => _call(
        id: '$i',
        createdAt: DateTime.utc(2026, 1, i + 1),
      ),
    );
    final merged = mergeCallHistories([list], limit: 2);
    expect(merged, hasLength(2));
    expect(merged.first.id, '4');
  });

  test('mergeCallHistories handles empty input', () {
    expect(mergeCallHistories([]), isEmpty);
    expect(mergeCallHistories([[], []]), isEmpty);
  });
}
import 'package:dev_hub/features/calls/domain/call_history_presenter.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:flutter_test/flutter_test.dart';

TeamCallEntity _entity({
  TeamCallStatus status = TeamCallStatus.ended,
  int? durationSeconds,
  DateTime? answeredAt,
  bool group = false,
}) {
  return TeamCallEntity(
    id: 'c1',
    workspaceId: 'ws',
    teamId: '1',
    channelName: 'ch',
    callerUid: 'uid-a',
    callerName: 'Alice',
    calleeUid: 'uid-b',
    calleeName: 'Bob',
    mediaType: CallMediaType.video,
    status: status,
    createdAt: DateTime.utc(2026, 3, 1, 14, 30),
    answeredAt: answeredAt,
    durationSeconds: durationSeconds,
    inviteMode: group
        ? TeamCallInviteMode.selectedMembers
        : TeamCallInviteMode.oneToOne,
    inviteeUids: group ? const ['uid-b', 'uid-c'] : const ['uid-b'],
    inviteeNames: group ? const ['Bob', 'Carol'] : const ['Bob'],
  );
}

void main() {
  group('callOutcomeLabel', () {
    test('missed and declined', () {
      expect(
        callOutcomeLabel(_entity(status: TeamCallStatus.missed), 'uid-b'),
        'Missed',
      );
      expect(
        callOutcomeLabel(_entity(status: TeamCallStatus.declined), 'uid-b'),
        'Declined',
      );
    });

    test('answered when ended with duration', () {
      expect(
        callOutcomeLabel(
          _entity(
            status: TeamCallStatus.ended,
            durationSeconds: 90,
            answeredAt: DateTime.utc(2026),
          ),
          'uid-b',
        ),
        'Answered',
      );
    });

    test('missed-style ended without answer for callee', () {
      expect(
        callOutcomeLabel(
          _entity(status: TeamCallStatus.ended, durationSeconds: 0),
          'uid-b',
        ),
        'No answer',
      );
    });
  });

  group('formatCallDuration', () {
    test('formats minutes and seconds', () {
      expect(formatCallDuration(90), '1m 30s');
      expect(formatCallDuration(45), '45s');
      expect(formatCallDuration(null), '');
      expect(formatCallDuration(0), '');
    });
  });

  group('participantsLabel', () {
    test('1:1 shows both names', () {
      expect(participantsLabel(_entity()), 'Alice, Bob');
    });

    test('group lists unique invitees', () {
      expect(
        participantsLabel(_entity(group: true)),
        'Alice, Bob, Carol',
      );
    });
  });

  group('callDirectionLabel', () {
    test('incoming vs outgoing', () {
      expect(callDirectionLabel(_entity(), 'uid-a'), 'Outgoing');
      expect(callDirectionLabel(_entity(), 'uid-b'), 'Incoming');
    });
  });
}
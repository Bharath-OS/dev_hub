import 'package:dev_hub/features/calls/domain/call_lifecycle.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CallLifecycle.reasonForRemoteStatus', () {
    test('maps terminal statuses', () {
      expect(
        CallLifecycle.reasonForRemoteStatus(TeamCallStatus.ended),
        CallEndReason.remoteEnded,
      );
      expect(
        CallLifecycle.reasonForRemoteStatus(TeamCallStatus.declined),
        CallEndReason.remoteDeclined,
      );
      expect(
        CallLifecycle.reasonForRemoteStatus(TeamCallStatus.missed),
        CallEndReason.missed,
      );
    });

    test('ignores non-terminal statuses', () {
      expect(
        CallLifecycle.reasonForRemoteStatus(TeamCallStatus.ringing),
        isNull,
      );
      expect(
        CallLifecycle.reasonForRemoteStatus(TeamCallStatus.accepted),
        isNull,
      );
    });
  });

  group('CallEndReason messages', () {
    test('user-facing copy', () {
      expect(CallEndReason.remoteEnded.userMessage, 'Call ended');
      expect(CallEndReason.remoteDeclined.userMessage, 'Call declined');
      expect(CallEndReason.missed.userMessage, 'No answer');
    });
  });

  group('CallLifecycle.shouldSuppressIncoming', () {
    test('suppresses when already presenting the same call', () {
      expect(
        CallLifecycle.shouldSuppressIncoming(
          alreadyInCallUi: false,
          presentedCallId: 'c1',
          incomingCallId: 'c1',
        ),
        isTrue,
      );
    });

    test('suppresses when already in another call UI', () {
      expect(
        CallLifecycle.shouldSuppressIncoming(
          alreadyInCallUi: true,
          presentedCallId: null,
          incomingCallId: 'c2',
        ),
        isTrue,
      );
    });

    test('allows when idle', () {
      expect(
        CallLifecycle.shouldSuppressIncoming(
          alreadyInCallUi: false,
          presentedCallId: null,
          incomingCallId: 'c3',
        ),
        isFalse,
      );
    });
  });

  group('CallLifecycle.shouldEndForEmptyRemotes', () {
    test('1:1 ends when remotes empty', () {
      expect(
        CallLifecycle.shouldEndForEmptyRemotes(
          isGroupCall: false,
          remainingRemoteCount: 0,
          callDocTerminal: false,
        ),
        isTrue,
      );
    });

    test('group does not end while remotes remain', () {
      expect(
        CallLifecycle.shouldEndForEmptyRemotes(
          isGroupCall: true,
          remainingRemoteCount: 1,
          callDocTerminal: true,
        ),
        isFalse,
      );
    });

    test('group ends only when empty and call doc terminal', () {
      expect(
        CallLifecycle.shouldEndForEmptyRemotes(
          isGroupCall: true,
          remainingRemoteCount: 0,
          callDocTerminal: false,
        ),
        isFalse,
      );
      expect(
        CallLifecycle.shouldEndForEmptyRemotes(
          isGroupCall: true,
          remainingRemoteCount: 0,
          callDocTerminal: true,
        ),
        isTrue,
      );
    });
  });

  group('CallLifecycle.rejoinGraceForOffline', () {
    test('1:1 dropped waits 15s', () {
      expect(
        CallLifecycle.rejoinGraceForOffline(isGroupCall: false, dropped: true),
        const Duration(seconds: 15),
      );
    });

    test('quit or group has no grace', () {
      expect(
        CallLifecycle.rejoinGraceForOffline(isGroupCall: false, dropped: false),
        isNull,
      );
      expect(
        CallLifecycle.rejoinGraceForOffline(isGroupCall: true, dropped: true),
        isNull,
      );
    });
  });
}

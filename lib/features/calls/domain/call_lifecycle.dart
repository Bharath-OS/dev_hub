import 'package:dev_hub/features/calls/domain/call_types.dart';

/// Why the local UI should leave / close the call screen.
enum CallEndReason {
  localHangup,
  remoteEnded,
  remoteDeclined,
  missed,
  remoteLeftChannel,
  busy,
}

extension CallEndReasonX on CallEndReason {
  String get userMessage => switch (this) {
    CallEndReason.localHangup => 'Call ended',
    CallEndReason.remoteEnded => 'Call ended',
    CallEndReason.remoteDeclined => 'Call declined',
    CallEndReason.missed => 'No answer',
    CallEndReason.remoteLeftChannel => 'Call ended',
    CallEndReason.busy => 'Already in a call',
  };

  TeamCallStatus get terminalStatus => switch (this) {
    CallEndReason.remoteDeclined => TeamCallStatus.declined,
    CallEndReason.missed => TeamCallStatus.missed,
    _ => TeamCallStatus.ended,
  };
}

/// Pure call lifecycle decisions (unit-tested).
abstract final class CallLifecycle {
  /// Map a Firestore call status to a remote-end reason, if terminal.
  static CallEndReason? reasonForRemoteStatus(TeamCallStatus status) {
    return switch (status) {
      TeamCallStatus.ended => CallEndReason.remoteEnded,
      TeamCallStatus.declined => CallEndReason.remoteDeclined,
      TeamCallStatus.missed => CallEndReason.missed,
      TeamCallStatus.ringing || TeamCallStatus.accepted => null,
    };
  }

  /// Whether a second incoming call should be suppressed.
  static bool shouldSuppressIncoming({
    required bool alreadyInCallUi,
    required String? presentedCallId,
    required String incomingCallId,
  }) {
    if (presentedCallId == incomingCallId) return true;
    return alreadyInCallUi;
  }

  /// End locally only when no remotes remain and (1:1 or call doc terminal).
  static bool shouldEndForEmptyRemotes({
    required bool isGroupCall,
    required int remainingRemoteCount,
    required bool callDocTerminal,
  }) {
    if (remainingRemoteCount > 0) return false;
    if (!isGroupCall) return true;
    return callDocTerminal;
  }

  /// 1:1 network drops wait briefly for rejoin before ending.
  static Duration? rejoinGraceForOffline({
    required bool isGroupCall,
    required bool dropped,
  }) {
    if (!isGroupCall && dropped) {
      return const Duration(seconds: 15);
    }
    return null;
  }
}

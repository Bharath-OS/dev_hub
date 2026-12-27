import 'package:cloud_functions/cloud_functions.dart';

/// Friendly copy for call join / listen / leave failures (no raw exceptions).
abstract final class CallUserMessages {
  static const incomingListenFailed = "Couldn't check for incoming calls";
  static const callListenLost = 'Connection to call lost';
  static const leaveFailed = "Couldn't leave the call cleanly. Try again.";
  static const respondFailed = "Couldn't update the call. Try again.";
  static const timeoutWriteFailed =
      "Couldn't mark the call as missed. Try again.";
  static const callHistoryFailed =
      'Could not load call history. Check your connection and try again.';
  static const joinFailed =
      'Could not join the call. Check your connection and try again.';
  static const joinServiceFailed = 'Could not connect to the call service.';
  static const agoraNotConfigured =
      'Agora App ID is not configured for this build.';

  /// Maps Cloud Functions failures by [FirebaseFunctionsException.code] only.
  static String joinFailure(Object error) {
    if (error is FirebaseFunctionsException) {
      return switch (error.code) {
        'unavailable' || 'deadline-exceeded' || 'resource-exhausted' =>
          joinFailed,
        _ => joinServiceFailed,
      };
    }
    return joinFailed;
  }
}

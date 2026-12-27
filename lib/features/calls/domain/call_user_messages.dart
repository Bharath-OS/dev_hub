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
  static const previewFailed =
      'Camera preview unavailable. You can still place the call.';
  static const cancelFailed = "Couldn't end the call. Try again.";
  static const teamsLoadFailed =
      'Could not load your teams. Check your connection and try again.';
  static const pushOpenFailed =
      "Couldn't open the incoming call. Try again from Calls.";
  static const callEnded = 'This call has ended';
  static const teamsPartialLoadFailed =
      "Couldn't load some teams. Pull to refresh or tap Retry.";
  static const startFailed =
      'Could not start the call. Check your connection and try again.';
  static const startServiceFailed = 'Could not start the call. Try again.';
  static const startPermissionFailed =
      'You do not have permission to start this call.';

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

  /// Maps start_team_call Cloud Functions failures by code (never raw message).
  static String startFailure(Object error) {
    if (error is FirebaseFunctionsException) {
      return switch (error.code) {
        'unavailable' || 'deadline-exceeded' || 'resource-exhausted' =>
          startFailed,
        'permission-denied' || 'unauthenticated' => startPermissionFailed,
        'not-found' =>
          'That team or teammate could not be found. Try again.',
        'invalid-argument' || 'failed-precondition' =>
          'Could not start the call. Check your selection and try again.',
        _ => startServiceFailed,
      };
    }
    return startServiceFailed;
  }
}

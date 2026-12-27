import 'package:cloud_functions/cloud_functions.dart';

/// Friendly copy for call join / listen / leave failures (no raw exceptions).
abstract final class CallUserMessages {
  static const incomingListenFailed = "Couldn't check for incoming calls";
  static const leaveFailed = "Couldn't leave the call cleanly. Try again.";
  static const respondFailed = "Couldn't update the call. Try again.";
  static const joinFailed =
      'Could not join the call. Check your connection and try again.';
  static const joinServiceFailed = 'Could not connect to the call service.';
  static const agoraNotConfigured =
      'Agora App ID is not configured for this build.';

  static String joinFailure(Object error) {
    if (error is FirebaseFunctionsException) {
      final message = error.message?.trim();
      if (message != null && message.isNotEmpty) {
        // Prefer short known phrases; avoid dumping internal codes.
        if (message.length <= 80 && !message.contains('Exception')) {
          return message;
        }
      }
      return joinServiceFailed;
    }
    return joinFailed;
  }
}

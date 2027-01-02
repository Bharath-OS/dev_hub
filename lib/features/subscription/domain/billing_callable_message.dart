import 'package:cloud_functions/cloud_functions.dart';
import 'package:dev_hub/core/errors/failure_messages.dart';

/// Shows the Cloud Function message for billing actions the server already named.
String billingCallableMessage(Object error, {required String fallback}) {
  if (error is FirebaseFunctionsException) {
    final message = error.message?.trim() ?? '';
    if (message.isNotEmpty &&
        message.length <= 180 &&
        !message.contains('\n') &&
        error.code != 'internal' &&
        error.code != 'unknown') {
      return message;
    }
  }
  return failureMessage(error, fallback: fallback);
}

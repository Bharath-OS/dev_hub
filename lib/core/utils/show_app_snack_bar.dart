import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

enum AppSnackKind { error, success, info }

/// Shared in-app feedback. Prefer [showAppError] / [showAppSuccess] over
/// ad-hoc [SnackBar]s. Compatible with PR #65 error-feedback helpers.
void showAppSnackBar({
  required String message,
  required BuildContext context,
  AppSnackKind kind = AppSnackKind.info,
  bool replaceCurrent = true,
}) {
  showAppFeedback(context, message, kind: kind, replaceCurrent: replaceCurrent);
}

/// Shows mapped, user-facing error copy for any [Failure] / platform error.
///
/// [message] overrides mapped copy when non-empty (use only for already
/// friendly strings). Raw errors are logged inside [failureMessage].
void showAppError(
  BuildContext context,
  Object? error, {
  String fallback = kGenericFailureMessage,
  String? message,
  bool replaceCurrent = true,
  ScaffoldMessengerState? messenger,
}) {
  final mapped = failureMessage(error, fallback: fallback);
  final offline = OfflineSyncFailure().message;
  final isOfflineSync = _isOfflineWriteFeedback(error, mapped);
  final override = message?.trim();
  final text = isOfflineSync
      ? offline
      : ((override != null && override.isNotEmpty) ? override : mapped);
  showAppFeedback(
    context,
    text,
    kind: AppSnackKind.error,
    replaceCurrent: replaceCurrent,
    messenger: messenger,
  );
}

void showAppSuccess(
  BuildContext context,
  String message, {
  bool replaceCurrent = true,
}) {
  showAppFeedback(
    context,
    message,
    kind: AppSnackKind.success,
    replaceCurrent: replaceCurrent,
  );
}

void showAppFeedback(
  BuildContext context,
  String message, {
  AppSnackKind kind = AppSnackKind.info,
  bool replaceCurrent = true,
  ScaffoldMessengerState? messenger,
}) {
  final trimmed = message.trim();
  if (trimmed.isEmpty) return;
  if (messenger == null && !context.mounted) return;

  final target = messenger ?? ScaffoldMessenger.of(context);
  if (replaceCurrent) {
    target.removeCurrentSnackBar();
  }
  Color? background;
  TextStyle? style;
  if (messenger == null || context.mounted) {
    final scheme = Theme.of(context).colorScheme;
    background = switch (kind) {
      AppSnackKind.error => scheme.error,
      AppSnackKind.success => scheme.primary,
      AppSnackKind.info => null,
    };
    style = kind == AppSnackKind.info
        ? null
        : TextStyle(
            color: kind == AppSnackKind.error
                ? scheme.onError
                : scheme.onPrimary,
          );
  }
  target.showSnackBar(
    SnackBar(
      backgroundColor: background,
      content: Text(trimmed, style: style),
    ),
  );
}

bool _isOfflineWriteFeedback(Object? error, String mapped) {
  if (error is OfflineSyncFailure) return true;
  if (mapped == OfflineSyncFailure().message) return true;
  if (error is FirebaseException) {
    switch (error.code) {
      case 'unavailable':
      case 'deadline-exceeded':
      case 'network-request-failed':
        return true;
    }
  }
  return false;
}

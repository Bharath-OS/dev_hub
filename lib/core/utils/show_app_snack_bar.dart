import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:material_ui/material_ui.dart';

enum AppSnackKind { error, success, info }

/// Shared, reusable in-app feedback. Prefer [showAppError] / [showAppSuccess]
/// over ad-hoc [SnackBar]s so contrast and copy stay consistent.
///
/// Signature aligned with PR #65 (`cursor/error-feedback-99b2`): [showAppError]
/// has no `messenger` param. Surviving-pop call sites use
/// [showAppFeedbackOnMessenger].
void showAppSnackBar({
  required String message,
  required BuildContext context,
  AppSnackKind kind = AppSnackKind.info,
  bool replaceCurrent = true,
}) {
  showAppFeedback(context, message, kind: kind, replaceCurrent: replaceCurrent);
}

/// Shows a mapped, user-facing error for any [Failure] / platform error.
///
/// [message] overrides mapped copy when non-empty (use only for already
/// friendly strings), except when [error] is an offline write timeout —
/// then the offline "will sync" copy always wins so call sites with fixed
/// action text stay consistent.
void showAppError(
  BuildContext context,
  Object? error, {
  String fallback = kGenericFailureMessage,
  String? message,
  bool replaceCurrent = true,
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
  );
}

/// Confirms a successful action when the UI would otherwise stay silent.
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

/// Canonical snackbar with [AppColors] + [AppTextStyles] only.
///
/// Signature matches PR #65 (`showAppFeedback(context, message, {kind})`).
void showAppFeedback(
  BuildContext context,
  String message, {
  AppSnackKind kind = AppSnackKind.info,
  bool replaceCurrent = true,
}) {
  final trimmed = message.trim();
  if (trimmed.isEmpty || !context.mounted) return;
  showAppFeedbackOnMessenger(
    ScaffoldMessenger.of(context),
    trimmed,
    kind: kind,
    replaceCurrent: replaceCurrent,
  );
}

/// Shows feedback on a captured [ScaffoldMessengerState] (e.g. after route pop).
/// Additive helper for call screens; not required by PR #65.
void showAppFeedbackOnMessenger(
  ScaffoldMessengerState messenger,
  String message, {
  AppSnackKind kind = AppSnackKind.info,
  bool replaceCurrent = true,
}) {
  final trimmed = message.trim();
  if (trimmed.isEmpty || !messenger.mounted) return;

  final Color background;
  final Color foreground;
  switch (kind) {
    case AppSnackKind.error:
      background = AppColors.error;
      foreground = AppColors.onError;
    case AppSnackKind.success:
      background = AppColors.success;
      foreground = AppColors.onSuccess;
    case AppSnackKind.info:
      background = AppColors.info;
      foreground = AppColors.onInfo;
  }

  if (replaceCurrent) {
    messenger.removeCurrentSnackBar();
  }
  messenger.showSnackBar(
    SnackBar(
      backgroundColor: background,
      behavior: SnackBarBehavior.floating,
      content: Text(
        trimmed,
        style: AppTextStyles.bodyCompact.copyWith(color: foreground),
      ),
    ),
  );
}

bool _isOfflineWriteFeedback(Object? error, String mapped) {
  if (error is OfflineSyncFailure) return true;
  if (mapped == OfflineSyncFailure().message) return true;
  return false;
}

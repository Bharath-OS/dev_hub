import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:material_ui/material_ui.dart';

enum AppSnackKind { error, success, info }

/// Shared, reusable in-app feedback. Prefer [showAppError] / [showAppSuccess]
/// over ad-hoc [SnackBar]s so contrast and copy stay consistent.
void showAppSnackBar({
  required String message,
  required BuildContext context,
  AppSnackKind kind = AppSnackKind.info,
}) {
  showAppFeedback(context, message, kind: kind);
}

/// Shows a mapped, user-facing error for any [Failure] / platform error.
void showAppError(
  BuildContext context,
  Object? error, {
  String fallback = 'Something went wrong. Please try again.',
  String? message,
}) {
  final text = (message != null && message.trim().isNotEmpty)
      ? message.trim()
      : failureMessage(error, fallback: fallback);
  showAppFeedback(context, text, kind: AppSnackKind.error);
}

/// Confirms a successful action when the UI would otherwise stay silent.
void showAppSuccess(BuildContext context, String message) {
  showAppFeedback(context, message, kind: AppSnackKind.success);
}

/// Canonical snackbar with AppColors + AppTextStyles only.
void showAppFeedback(
  BuildContext context,
  String message, {
  AppSnackKind kind = AppSnackKind.info,
}) {
  final trimmed = message.trim();
  if (trimmed.isEmpty || !context.mounted) return;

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

  ScaffoldMessenger.of(context)
    ..removeCurrentSnackBar()
    ..showSnackBar(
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

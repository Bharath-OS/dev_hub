import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/core/utils/color_contrast.dart';
import 'package:dev_hub/shared/presentation/widgets/host_scaffold_messenger.dart';
import 'package:material_ui/material_ui.dart';

enum AppSnackKind { error, success, info }

/// Background / foreground pairs that meet WCAG AA (≥ 4.5:1).
({Color background, Color foreground}) appSnackColors(AppSnackKind kind) {
  switch (kind) {
    case AppSnackKind.error:
      return (background: AppColors.error, foreground: AppColors.onError);
    case AppSnackKind.success:
      // Darker green than AppColors.success so white text stays ≥ 4.5:1.
      return (
        background: AppColors.onSuccessContainer,
        foreground: AppColors.white,
      );
    case AppSnackKind.info:
      return (
        background: AppColors.onInfoContainer,
        foreground: AppColors.white,
      );
  }
}

/// Shared, reusable in-app feedback. Prefer [showAppError] / [showAppSuccess]
/// over ad-hoc [SnackBar]s so contrast and copy stay consistent.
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
/// [message] fully overrides mapped copy when non-empty (use only for already
/// friendly strings). Otherwise [error] is mapped via [failureMessage].
void showAppError(
  BuildContext context,
  Object? error, {
  String fallback = kGenericFailureMessage,
  String? message,
  bool replaceCurrent = true,
}) {
  final override = message?.trim();
  final text = (override != null && override.isNotEmpty)
      ? override
      : failureMessage(error, fallback: fallback);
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

/// Shows success on the **host** scaffold messenger (outside a modal sheet).
///
/// Use after a sheet completes successfully so the snackbar is not disposed
/// with the sheet's isolated [ScaffoldMessenger]. Prefer popping the sheet
/// first, then calling this; when called from inside a sheet, the host
/// messenger captured at [CustomBottomSheet.show] is used.
void showAppSuccessOnHost(
  BuildContext context,
  String message, {
  bool replaceCurrent = true,
}) {
  final trimmed = message.trim();
  if (trimmed.isEmpty) return;

  final host = HostScaffoldMessenger.maybeOf(context);
  if (host != null) {
    _showOnMessenger(
      host,
      trimmed,
      kind: AppSnackKind.success,
      replaceCurrent: replaceCurrent,
    );
    return;
  }

  showAppSuccess(context, trimmed, replaceCurrent: replaceCurrent);
}

/// Canonical snackbar with AppColors + AppTextStyles only.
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
  _showOnMessenger(
    target,
    trimmed,
    kind: kind,
    replaceCurrent: replaceCurrent,
  );
}

void _showOnMessenger(
  ScaffoldMessengerState messenger,
  String message, {
  required AppSnackKind kind,
  required bool replaceCurrent,
}) {
  final colors = appSnackColors(kind);
  assert(
    meetsWcagAaContrast(colors.foreground, colors.background),
    'App snackbar $kind must meet 4.5:1 contrast',
  );

  if (replaceCurrent) {
    messenger.removeCurrentSnackBar();
  }
  messenger.showSnackBar(
    SnackBar(
      backgroundColor: colors.background,
      behavior: SnackBarBehavior.floating,
      content: Text(
        message,
        style: AppTextStyles.bodyCompact.copyWith(color: colors.foreground),
      ),
    ),
  );
}

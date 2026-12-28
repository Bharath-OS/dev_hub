import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/core/errors/failures.dart';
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

/// Schedules a success snack on the root/host messenger for after the current
/// route pops. SnackBars are route-scoped; showing before [Navigator.pop] on
/// a detail page (especially phone widths) clears the snack with the route.
///
/// Call this **before** popping; the snack appears on the screen that remains.
void showAppSuccessSurvivingPop(
  BuildContext context,
  String message, {
  bool replaceCurrent = true,
}) {
  final trimmed = message.trim();
  if (trimmed.isEmpty) return;

  final messenger =
      HostScaffoldMessenger.maybeOf(context) ?? ScaffoldMessenger.of(context);
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!messenger.mounted) return;
    _showOnMessenger(
      messenger,
      trimmed,
      kind: AppSnackKind.success,
      replaceCurrent: replaceCurrent,
    );
  });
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

/// Shows feedback on a captured [ScaffoldMessengerState] without [BuildContext]
/// (e.g. after an async gap or route pop).
void showAppFeedbackOnMessenger(
  ScaffoldMessengerState messenger,
  String message, {
  AppSnackKind kind = AppSnackKind.info,
  bool replaceCurrent = true,
}) {
  final trimmed = message.trim();
  if (trimmed.isEmpty || !messenger.mounted) return;
  _showOnMessenger(
    messenger,
    trimmed,
    kind: kind,
    replaceCurrent: replaceCurrent,
  );
}

/// True for offline write timeouts / unavailable network so fixed action copy
/// does not hide the "will sync" message.
bool _isOfflineWriteFeedback(Object? error, String mapped) {
  if (isOfflineSyncError(error)) return true;
  return mapped == OfflineSyncFailure().message;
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

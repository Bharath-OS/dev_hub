import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:material_ui/material_ui.dart';

/// Thin wrapper kept for existing call sites. All variants use the shared
/// [showAppFeedback] implementation.
class CustomSnackBar {
  static void show({
    required BuildContext context,
    required String message,
    required Color color,
    Color? foregroundColor,
  }) {
    showAppFeedback(
      context,
      message,
      kind: _kindFor(color),
      foregroundColor: foregroundColor,
    );
  }

  static AppSnackKind _kindFor(Color color) {
    if (color == AppColors.error || color == AppColors.onErrorContainer) {
      return AppSnackKind.error;
    }
    if (color == AppColors.snackbarSuccess ||
        color == AppColors.success ||
        color == AppColors.onSuccessContainer) {
      return AppSnackKind.success;
    }
    return AppSnackKind.info;
  }

  /// WCAG AA success snackbar (≥4.5:1). Prefer this over [AppColors.success].
  static void showSuccess({
    required BuildContext context,
    required String message,
  }) {
    showAppSuccess(context, message);
  }

  /// WCAG AA info snackbar (≥4.5:1). Prefer this over [AppColors.info].
  static void showInfo({
    required BuildContext context,
    required String message,
  }) {
    showAppFeedback(context, message, kind: AppSnackKind.info);
  }
}

/// Root-messenger success toast (survives route changes when needed).
void showSuccessSnackBar(BuildContext context, String message) {
  CustomSnackBar.showSuccess(context: context, message: message);
}

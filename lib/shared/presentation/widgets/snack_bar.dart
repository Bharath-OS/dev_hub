import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:material_ui/material_ui.dart';

class CustomSnackBar {
  static void show({
    required BuildContext context,
    required String message,
    required Color color,
    Color? foregroundColor,
  }) {
    final fg =
        foregroundColor ??
        (color == AppColors.snackbarSuccess
            ? AppColors.onSnackbarSuccess
            : AppColors.white);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, style: TextStyle(color: fg)),
          backgroundColor: color,
        ),
      );
  }

  /// WCAG AA success snackbar (≥4.5:1). Prefer this over [AppColors.success].
  static void showSuccess({
    required BuildContext context,
    required String message,
  }) {
    show(
      context: context,
      message: message,
      color: AppColors.snackbarSuccess,
      foregroundColor: AppColors.onSnackbarSuccess,
    );
  }
}

/// Root-messenger success toast (survives route changes when needed).
void showSuccessSnackBar(BuildContext context, String message) {
  CustomSnackBar.showSuccess(context: context, message: message);
}

import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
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
            : color == AppColors.snackbarInfo || color == AppColors.info
            ? AppColors.onSnackbarInfo
            : color == AppColors.error
            ? AppColors.onError
            : AppColors.white);
    final bg = color == AppColors.info ? AppColors.snackbarInfo : color;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, style: AppTextStyles.body.copyWith(color: fg)),
          backgroundColor: bg,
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

  /// WCAG AA info snackbar (≥4.5:1). Prefer this over [AppColors.info].
  static void showInfo({
    required BuildContext context,
    required String message,
  }) {
    show(
      context: context,
      message: message,
      color: AppColors.snackbarInfo,
      foregroundColor: AppColors.onSnackbarInfo,
    );
  }
}

/// Root-messenger success toast (survives route changes when needed).
void showSuccessSnackBar(BuildContext context, String message) {
  CustomSnackBar.showSuccess(context: context, message: message);
}

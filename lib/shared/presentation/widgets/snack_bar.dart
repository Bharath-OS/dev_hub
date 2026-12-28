import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:material_ui/material_ui.dart';

/// Thin wrapper kept for existing call sites. Prefer [showAppError] /
/// [showAppSuccess] for new code.
class CustomSnackBar {
  static void show({
    required BuildContext context,
    required String message,
    required Color color,
  }) {
    final kind = _kindFor(color);
    showAppFeedback(context, message, kind: kind);
  }

  static AppSnackKind _kindFor(Color color) {
    if (color == AppColors.error || color == AppColors.onErrorContainer) {
      return AppSnackKind.error;
    }
    if (color == AppColors.success || color == AppColors.onSuccessContainer) {
      return AppSnackKind.success;
    }
    return AppSnackKind.info;
  }
}

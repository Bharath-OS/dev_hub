import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:material_ui/material_ui.dart';

class AppTheme {
  static final appTheme = ThemeData.light(useMaterial3: true).copyWith(
    scaffoldBackgroundColor: AppColors.surfaceContainerLow,
    colorScheme: ColorScheme.light(
      primary: AppColors.primaryContainer,
      onPrimary: AppColors.white,
      secondary: AppColors.secondary,
      onSecondary: AppColors.onSecondary,
      surface: AppColors.white,
      onSurface: AppColors.onSurface,
      error: AppColors.error,
      onError: AppColors.onError,
      outline: AppColors.outline,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.white,
      foregroundColor: AppColors.headingTextColor,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      iconTheme: IconThemeData(color: AppColors.headingTextColor),
      actionsIconTheme: IconThemeData(color: AppColors.headingTextColor),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.primaryContainer,
      foregroundColor: AppColors.white,
      elevation: 3,
      focusElevation: 4,
      hoverElevation: 4,
      highlightElevation: 4,
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.border,
      thickness: 1,
      space: 1,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shadowColor: AppColors.black.withValues(alpha: 0.14),
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      textStyle: AppTextStyles.body.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: AppColors.headingTextColor,
      ),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return AppTextStyles.body.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: AppColors.mutedTextColor.withValues(alpha: 0.55),
          );
        }
        return AppTextStyles.body.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: AppColors.headingTextColor,
        );
      }),
      enableFeedback: true,
      menuPadding: const EdgeInsets.symmetric(vertical: 8),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: AppColors.headingTextColor,
        minimumSize: const Size(48, 48),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    ),
  );

  static final darkTheme = ThemeData.dark(useMaterial3: true).copyWith(
    scaffoldBackgroundColor: const Color(0xFF121318),
    colorScheme: const ColorScheme.dark(
      primary: AppColors.primaryContainer,
      onPrimary: AppColors.white,
      secondary: AppColors.secondary,
      onSecondary: AppColors.onSecondary,
      surface: Color(0xFF1C1B22),
      onSurface: Color(0xFFE6E1E8),
      error: AppColors.error,
      onError: AppColors.onError,
      outline: Color(0xFF938F99),
      surfaceContainerLow: Color(0xFF121318),
      primaryContainer: Color(0xFF3B4CCA),
      onPrimaryContainer: Color(0xFFDEE0FF),
      secondaryContainer: Color(0xFF3F4943),
      onSecondaryContainer: Color(0xFFDCE5DD),
      outlineVariant: Color(0xFF49454F),
    ),
    appBarTheme: const AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.primaryContainer,
      foregroundColor: AppColors.white,
    ),
  );
}

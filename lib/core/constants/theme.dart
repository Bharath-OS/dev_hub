import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:material_ui/material_ui.dart';

class AppTheme {
  static PopupMenuThemeData _popupMenuTheme({
    required Color background,
    required Color foreground,
    required Color muted,
    required Color border,
  }) {
    return PopupMenuThemeData(
      color: background,
      surfaceTintColor: AppColors.transparent,
      elevation: 8,
      shadowColor: AppColors.black.withValues(alpha: 0.14),
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: border),
      ),
      textStyle: AppTextStyles.body.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: foreground,
      ),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return AppTextStyles.body.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: muted.withValues(alpha: 0.7),
          );
        }
        return AppTextStyles.body.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: foreground,
        );
      }),
      enableFeedback: true,
      menuPadding: const EdgeInsets.symmetric(vertical: 8),
    );
  }

  static DropdownMenuThemeData _dropdownMenuTheme({
    required Color background,
    required Color foreground,
  }) {
    return DropdownMenuThemeData(
      textStyle: AppTextStyles.bodyMedium.copyWith(color: foreground),
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(background),
        surfaceTintColor: const WidgetStatePropertyAll(AppColors.transparent),
      ),
    );
  }

  static final appTheme = ThemeData.light(useMaterial3: true).copyWith(
    scaffoldBackgroundColor: AppColors.surfaceContainerLow,
    canvasColor: AppColors.white,
    colorScheme: const ColorScheme.light(
      primary: AppColors.primaryContainer,
      onPrimary: AppColors.white,
      primaryContainer: AppColors.primaryFixed,
      onPrimaryContainer: AppColors.onPrimaryFixed,
      secondary: AppColors.secondary,
      onSecondary: AppColors.onSecondary,
      surface: AppColors.white,
      onSurface: AppColors.onSurface,
      onSurfaceVariant: AppColors.onSurfaceVariant,
      error: AppColors.error,
      onError: AppColors.onError,
      errorContainer: AppColors.errorContainer,
      onErrorContainer: AppColors.onErrorContainer,
      outline: AppColors.outline,
      outlineVariant: AppColors.outlineVariant,
      surfaceContainerLow: AppColors.surfaceContainerLow,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.white,
      foregroundColor: AppColors.headingTextColor,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: AppColors.transparent,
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
    popupMenuTheme: _popupMenuTheme(
      background: AppColors.white,
      foreground: AppColors.headingTextColor,
      muted: AppColors.mutedTextColor,
      border: AppColors.border,
    ),
    dropdownMenuTheme: _dropdownMenuTheme(
      background: AppColors.white,
      foreground: AppColors.headingTextColor,
    ),
    textTheme: ThemeData.light(useMaterial3: true).textTheme.apply(
      bodyColor: AppColors.onSurface,
      displayColor: AppColors.onSurface,
      fontFamily: AppTextStyles.fontFamily,
    ),
    primaryTextTheme: ThemeData.light(useMaterial3: true).primaryTextTheme
        .apply(
          bodyColor: AppColors.white,
          displayColor: AppColors.white,
          fontFamily: AppTextStyles.fontFamily,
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
    scaffoldBackgroundColor: AppColors.darkScaffold,
    canvasColor: AppColors.darkSurface,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.darkPrimary,
      onPrimary: AppColors.darkOnPrimary,
      primaryContainer: AppColors.darkPrimaryContainer,
      onPrimaryContainer: AppColors.darkOnPrimaryContainer,
      secondary: AppColors.darkSecondary,
      onSecondary: AppColors.darkOnSecondary,
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkOnSurface,
      onSurfaceVariant: AppColors.darkOnSurfaceVariant,
      error: AppColors.darkError,
      onError: AppColors.darkOnError,
      errorContainer: AppColors.darkErrorContainer,
      onErrorContainer: AppColors.darkOnErrorContainer,
      outline: AppColors.darkOutline,
      outlineVariant: AppColors.darkOutlineVariant,
      surfaceContainerLow: AppColors.darkScaffold,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.darkSurface,
      foregroundColor: AppColors.darkOnSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: AppColors.transparent,
      iconTheme: IconThemeData(color: AppColors.darkOnSurface),
      actionsIconTheme: IconThemeData(color: AppColors.darkOnSurface),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.primaryContainer,
      foregroundColor: AppColors.white,
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.darkOutlineVariant,
      thickness: 1,
      space: 1,
    ),
    popupMenuTheme: _popupMenuTheme(
      background: AppColors.darkSurface,
      foreground: AppColors.darkOnSurface,
      muted: AppColors.darkOnSurfaceVariant,
      border: AppColors.darkOutlineVariant,
    ),
    dropdownMenuTheme: _dropdownMenuTheme(
      background: AppColors.darkSurface,
      foreground: AppColors.darkOnSurface,
    ),
    textTheme: ThemeData.dark(useMaterial3: true).textTheme.apply(
      bodyColor: AppColors.darkOnSurface,
      displayColor: AppColors.darkOnSurface,
      fontFamily: AppTextStyles.fontFamily,
    ),
    primaryTextTheme: ThemeData.dark(useMaterial3: true).primaryTextTheme.apply(
      bodyColor: AppColors.white,
      displayColor: AppColors.white,
      fontFamily: AppTextStyles.fontFamily,
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: AppColors.darkOnSurface,
        minimumSize: const Size(48, 48),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    ),
  );
}

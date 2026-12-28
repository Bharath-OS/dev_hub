import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:material_ui/material_ui.dart';

class AppTheme {
  static const Color _darkSurface = Color(0xFF1C1B22);
  static const Color _darkOnSurface = Color(0xFFE6E1E8);
  static const Color _darkOnSurfaceVariant = Color(0xFFC9C5D0);
  static const Color _darkScaffold = Color(0xFF121318);

  static PopupMenuThemeData _popupMenuTheme({
    required Color background,
    required Color foreground,
    required Color muted,
    required Color border,
  }) {
    return PopupMenuThemeData(
      color: background,
      surfaceTintColor: Colors.transparent,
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
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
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
      outline: AppColors.outline,
      outlineVariant: AppColors.outlineVariant,
      surfaceContainerLow: AppColors.surfaceContainerLow,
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
    scaffoldBackgroundColor: _darkScaffold,
    canvasColor: _darkSurface,
    colorScheme: const ColorScheme.dark(
      primary: Color(0xFFC3C0FF),
      onPrimary: Color(0xFF1B1464),
      primaryContainer: Color(0xFF3B4CCA),
      onPrimaryContainer: Color(0xFFDEE0FF),
      secondary: Color(0xFFC0C7D6),
      onSecondary: Color(0xFF151C27),
      surface: _darkSurface,
      onSurface: _darkOnSurface,
      onSurfaceVariant: _darkOnSurfaceVariant,
      error: AppColors.errorDark,
      onError: Color(0xFF690005),
      outline: Color(0xFF938F99),
      outlineVariant: Color(0xFF49454F),
      surfaceContainerLow: _darkScaffold,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: _darkSurface,
      foregroundColor: _darkOnSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      iconTheme: IconThemeData(color: _darkOnSurface),
      actionsIconTheme: IconThemeData(color: _darkOnSurface),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.primaryContainer,
      foregroundColor: AppColors.white,
    ),
    dividerTheme: const DividerThemeData(
      color: Color(0xFF49454F),
      thickness: 1,
      space: 1,
    ),
    popupMenuTheme: _popupMenuTheme(
      background: _darkSurface,
      foreground: _darkOnSurface,
      muted: _darkOnSurfaceVariant,
      border: const Color(0xFF49454F),
    ),
    dropdownMenuTheme: _dropdownMenuTheme(
      background: _darkSurface,
      foreground: _darkOnSurface,
    ),
    textTheme: ThemeData.dark(useMaterial3: true).textTheme.apply(
      bodyColor: _darkOnSurface,
      displayColor: _darkOnSurface,
      fontFamily: AppTextStyles.fontFamily,
    ),
    primaryTextTheme: ThemeData.dark(useMaterial3: true).primaryTextTheme.apply(
      bodyColor: AppColors.white,
      displayColor: AppColors.white,
      fontFamily: AppTextStyles.fontFamily,
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: _darkOnSurface,
        minimumSize: const Size(48, 48),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    ),
  );
}

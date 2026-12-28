import 'package:material_ui/material_ui.dart';
import 'app_colors.dart';

/// Centralized text styles matching design.md specification.
/// Colors are omitted so text inherits the active light/dark theme.
class AppTextStyles {
  AppTextStyles._();

  static const String fontFamily = 'Inter';

  /// Display style: 32px / 28px bold, letter spacing -0.02em
  static const TextStyle display = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 40 / 32,
    letterSpacing: -0.64, // -0.02em
  );

  /// Display Mobile style: 28px bold, letter spacing -0.02em
  static const TextStyle displayMobile = TextStyle(
    fontFamily: fontFamily,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 36 / 28,
    letterSpacing: -0.56,
  );

  /// Heading style: 24px semi-bold, letter spacing -0.01em
  static const TextStyle heading = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w600,
    height: 32 / 24,
    letterSpacing: -0.24,
  );

  /// Title style: 20px semi-bold
  static const TextStyle title = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 28 / 20,
  );

  /// Body style: 16px regular
  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 24 / 16,
  );

  /// Body Medium style: 16px medium
  static const TextStyle bodyMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    height: 24 / 16,
  );

  /// Compact body for dense surfaces (chat bubbles, compose field): 14px regular
  static const TextStyle bodyCompact = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 20 / 14,
  );

  /// Compact body medium: 14px medium
  static const TextStyle bodyCompactMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 20 / 14,
  );

  /// Caption style: 13px medium
  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 18 / 13,
  );

  /// Small caption for timestamps and dense meta: 11px medium
  static const TextStyle captionSmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 16 / 11,
  );

  /// Button text style: 15px semi-bold.
  /// Color is omitted so callers/themes supply [AppColors.onPrimaryFillOf] (or
  /// another adaptive foreground) via `copyWith` / button `foregroundColor`.
  static const TextStyle button = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 20 / 15,
  );

  /// Overline style: 10px bold, letter spacing 0.8px
  static const TextStyle overline = TextStyle(
    fontFamily: fontFamily,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    height: 14 / 10,
    letterSpacing: 0.8,
  );
}

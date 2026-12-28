import 'package:material_ui/material_ui.dart';

/// Clean and organized color palette for DevHub, strictly following design.md specs.
class AppColors {
  AppColors._();

  // Core Brand Colors
  static const Color primary = Color(0xFF2D1ACE);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFF3525CD);
  static const Color onPrimaryContainer = Color(0xFFB1AFFF);
  static const Color inversePrimary = Color(0xFFC3C0FF);
  static const Color surfaceTint = Color(0xFF4D44E3);

  // Secondary Tones
  static const Color secondary = Color(0xFF585F6C);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color secondaryContainer = Color(0xFFDCE2F3);
  static const Color onSecondaryContainer = Color(0xFF5E6572);

  // Tertiary Tones
  static const Color tertiary = Color(0xFF621500);
  static const Color onTertiary = Color(0xFFFFFFFF);
  static const Color tertiaryContainer = Color(0xFF892200);
  static const Color onTertiaryContainer = Color(0xFFFF9E82);

  // Surfaces & Backgrounds
  static const Color background = Color(0xFFFCF8FF);
  static const Color onBackground = Color(0xFF1B1B24);
  static const Color surface = Color(0xFFFCF8FF);
  static const Color surfaceDim = Color(0xFFDCD8E5);
  static const Color surfaceBright = Color(0xFFFCF8FF);
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFF5F2FF);
  static const Color surfaceContainer = Color(0xFFF0ECF9);
  static const Color surfaceContainerHigh = Color(0xFFEAE6F4);
  static const Color surfaceContainerHighest = Color(0xFFE4E1EE);
  static const Color onSurface = Color(0xFF1B1B24);
  static const Color onSurfaceVariant = Color(0xFF464555);

  // Outlines & Borders
  static const Color outline = Color(0xFF777587);
  static const Color outlineVariant = Color(0xFFC7C4D8);
  static const Color border = Color(0xFFE5E7EB);

  // Status & Semantic Colors
  // Error / Danger
  static const Color error = Color(0xFFBA1A1A);
  /// Dark-theme error (Material dark `error`) — readable on dark surfaces.
  static const Color errorDark = Color(0xFFFFB4AB);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF93000A);
  /// Dark-theme error container / on-container (Material dark error tones).
  static const Color errorContainerDark = Color(0xFF93000A);
  static const Color onErrorContainerDark = Color(0xFFFFDAD6);

  /// Brightness-aware error for text on theme surfaces (WCAG AA).
  static Color errorOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? errorDark : error;

  static Color errorContainerOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? errorContainerDark
      : errorContainer;

  static Color onErrorContainerOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? onErrorContainerDark
      : onErrorContainer;

  // Success
  static const Color success = Color(0xFF10B981);
  static const Color onSuccess = Color(0xFFFFFFFF);
  static const Color successContainer = Color(0xFFD1FAE5);
  static const Color onSuccessContainer = Color(0xFF065F46);

  /// Snackbar / floating success surface (WCAG AA ≥4.5:1 with [onSnackbarSuccess]).
  /// [success] (#10B981) on white text is only ~2.5:1 — use these for snackbars.
  static const Color snackbarSuccess = Color(0xFF047857);
  static const Color onSnackbarSuccess = Color(0xFFFFFFFF);

  // Warning
  static const Color warning = Color(0xFFF59E0B);
  static const Color onWarning = Color(0xFFFFFFFF);
  static const Color warningContainer = Color(0xFFFEF3C7);
  static const Color onWarningContainer = Color(0xFF92400E);

  // Info
  static const Color info = Color(0xFF3B82F6);
  static const Color onInfo = Color(0xFFFFFFFF);
  static const Color infoContainer = Color(0xFFDBEAFE);
  static const Color onInfoContainer = Color(0xFF1E40AF);

  /// Snackbar / floating info surface (WCAG AA ≥4.5:1 with [onSnackbarInfo]).
  /// [info] (#3B82F6) on white text is only ~3.7:1 — use these for snackbars.
  static const Color snackbarInfo = Color(0xFF1D4ED8);
  static const Color onSnackbarInfo = Color(0xFFFFFFFF);

  // Fixed Tones
  static const Color primaryFixed = Color(0xFFE2DFFF);
  static const Color primaryFixedDim = Color(0xFFC3C0FF);
  static const Color onPrimaryFixed = Color(0xFF0F0069);
  static const Color onPrimaryFixedVariant = Color(0xFF3323CC);

  static const Color secondaryFixed = Color(0xFFDCE2F3);
  static const Color secondaryFixedDim = Color(0xFFC0C7D6);
  static const Color onSecondaryFixed = Color(0xFF151C27);
  static const Color onSecondaryFixedVariant = Color(0xFF404754);

  static const Color tertiaryFixed = Color(0xFFFFDBD1);
  static const Color tertiaryFixedDim = Color(0xFFFFB5A0);
  static const Color onTertiaryFixed = Color(0xFF3B0900);
  static const Color onTertiaryFixedVariant = Color(0xFF872100);

  // Legacy & Alias Definitions for smooth compatibility
  static const Color bgColor = Color(0xFFFAFAFC);
  static const Color transparent = Colors.transparent;
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF111111);

  /// Immersive in-call backdrop and surfaces (always dark UI).
  static const Color callBackdrop = Color(0xFF101010);
  static const Color callSurface = Color(0xFF1A1A1A);
  static const Color callOnBackdrop = white;
  static const Color callOnBackdropMuted = Color(0xB3FFFFFF);
  static const Color callOnBackdropDim = Color(0x8AFFFFFF);
  static const Color callControlIdle = Color(0x3DFFFFFF);
  static const Color callControlOverlay = Color(0x1FFFFFFF);
  static const Color neutral = Color(0xFF777587);
  static const Color headingTextColor = Color(0xFF1B1B24);
  static const Color mutedTextColor = Color(0xFF464555);

  /// Theme-aware heading color so light text is used on dark surfaces.
  static Color headingOf(BuildContext context) =>
      Theme.of(context).colorScheme.onSurface;

  /// Theme-aware secondary text with enough contrast in light and dark mode.
  static Color mutedOf(BuildContext context) =>
      Theme.of(context).colorScheme.onSurfaceVariant;

  /// Theme-aware card/sheet surface.
  static Color cardOf(BuildContext context) =>
      Theme.of(context).colorScheme.surface;

  /// Theme-aware page background.
  static Color pageOf(BuildContext context) =>
      Theme.of(context).scaffoldBackgroundColor;

  /// Theme-aware border that stays visible on light and dark surfaces.
  static Color borderOf(BuildContext context) =>
      Theme.of(context).colorScheme.outlineVariant;

  /// Chip / soft fill with readable contrast against [pageOf] / [cardOf].
  static Color secondaryContainerOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF2F3540)
      : secondaryContainer;

  /// High-contrast accent for percentages and progress labels.
  static Color accentOf(BuildContext context) =>
      Theme.of(context).colorScheme.primary;

  // Gradients & Custom Widget Colors
  static const Color gradientColor = Color(0xFFD2CBFD);
  static const Color overviewGradientStart = Color(0xFF3525CD);
  static const Color overviewGradientEnd = Color(0xFF5B4EFF);
  static const Color pillBackground = Color(0xFFF3F0FF);
  static const Color quickActionBlue = Color(0xFFECEAFE);
  static const Color quickActionOrange = Color(0xFFFFF1EB);
  static const Color quickActionSky = Color(0xFFE8F1FF);
  static const Color quickActionGray = Color(0xFFF3F4F6);
  static const Color quickActionInviteIcon = Color(0xFFE05300);
  static const Color quickActionTaskIcon = Color(0xFF2563EB);

  /// Low-elevation card shadows (light surfaces).
  static const Color shadowSubtle = Color(0x08000000);
  static const Color shadowSoft = Color(0x05000000);

  /// Modal / pinned header scrim.
  static const Color scrimFaint = Color(0x33000000);

  /// Workspace hub tasks tab (dark-mode pill tokens).
  static const Color hubTasksHeaderDark = Color(0xFF2C2868);

  /// Light lavender foreground/on-header text for dark-mode task chips
  /// (not a surface fill — kept for contrast on [hubTasksHeaderDark]).
  static const Color hubTasksOnHeaderDark = Color(0xFFE8E6FF);
  @Deprecated(
    'Use hubTasksOnHeaderDark — this is a light foreground, not a surface',
  )
  static const Color hubTasksSurfaceDark = hubTasksOnHeaderDark;
  static const Color hubTasksAccentDark = Color(0xFFC3C0FF);

  /// Modal loading scrim and overlays.
  static const Color scrimOverlay = Color(0x33000000);

  /// Soft card elevation on light surfaces.
  static const Color cardShadow = Color(0x09000000);

  static const LinearGradient gradient = LinearGradient(
    colors: [Colors.transparent, Color(0xAAD1CAFD)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient overviewGradient = LinearGradient(
    colors: [overviewGradientStart, overviewGradientEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient softAccentGradient = LinearGradient(
    colors: [Color(0xFFEAE6F4), Color(0xFFFCF8FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Team chat bubbles & chrome (use these in chat/media feature UI only).
  static const Color chatOutgoingBubble = primaryContainer;
  static const Color chatTeamAvatarFill = secondaryContainer;
  static const Color chatSenderLabel = onPrimaryFixedVariant;
  static const Color chatAvatarFill = primaryFixed;
  static const Color chatIncomingBorder = border;
  static const Color chatTimestampMuted = outline;
  static const Color chatDateChipFill = surfaceContainerHigh;
  static const Color chatDateChipLabel = onSurfaceVariant;
  static const Color chatIncomingWaveInactive = onPrimaryContainer;

  static Color chatBubbleShadow(BuildContext context) =>
      Theme.of(context).colorScheme.shadow.withValues(alpha: 0.06);

  /// Subtle fill for pull-request activity cards (opened).
  static const Color chatPrOpenedAccent = info;
  static const Color chatPrOpenedHeader = infoContainer;
  static const Color chatPrOpenedChip = infoContainer;
  static const Color chatPrOpenedBorder = outlineVariant;

  /// Merged pull-request card colors.
  static const Color chatPrMergedHeader = primaryFixed;
  static const Color chatPrMergedChip = primaryFixedDim;
  static const Color chatPrMergedBorder = outlineVariant;

  /// Closed / rejected pull-request card colors.
  static const Color chatPrClosedAccent = warning;
  static const Color chatPrClosedHeader = warningContainer;
  static const Color chatPrClosedChip = warningContainer;
  static const Color chatPrClosedBorder = onWarningContainer;

  /// Approved pull-request card colors.
  static const Color chatPrApprovedAccent = success;
  static const Color chatPrApprovedHeader = successContainer;
  static const Color chatPrApprovedChip = successContainer;
  static const Color chatPrApprovedBorder = onSuccessContainer;
}

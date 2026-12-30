import 'package:material_ui/material_ui.dart';

/// Named foreground/background pair used by contrast tests.
class AppColorContrastPair {
  final String name;
  final Color foreground;
  final Color background;
  final double minRatio;

  const AppColorContrastPair({
    required this.name,
    required this.foreground,
    required this.background,
    this.minRatio = 4.5,
  });
}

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

  // ── Dark theme tokens (single source — AppTheme.darkTheme reads these) ──
  static const Color darkScaffold = Color(0xFF121318);
  static const Color darkSurface = Color(0xFF1C1B22);
  static const Color darkOnSurface = Color(0xFFE6E1E8);
  static const Color darkOnSurfaceVariant = Color(0xFFC9C5D0);
  static const Color darkOutline = Color(0xFF938F99);
  static const Color darkOutlineVariant = Color(0xFF49454F);
  static const Color darkPrimary = Color(0xFFC3C0FF);
  static const Color darkOnPrimary = Color(0xFF1B1464);
  static const Color darkPrimaryContainer = Color(0xFF3B4CCA);
  static const Color darkOnPrimaryContainer = Color(0xFFDEE0FF);
  static const Color darkSecondary = Color(0xFFC0C7D6);
  static const Color darkOnSecondary = Color(0xFF151C27);
  static const Color darkError = Color(0xFFFFB4AB);
  static const Color darkOnError = Color(0xFF690005);
  static const Color darkErrorContainer = Color(0xFF93000A);
  static const Color darkOnErrorContainer = Color(0xFFFFDAD6);
  static const Color darkSuccess = Color(0xFF6EE7B7);
  static const Color darkSuccessContainer = Color(0xFF064E3B);
  static const Color darkOnSuccessContainer = Color(0xFFA7F3D0);
  static const Color darkWarning = Color(0xFFFCD34D);
  static const Color darkWarningContainer = Color(0xFF3A2A10);
  static const Color darkOnWarningContainer = Color(0xFFFDE68A);
  static const Color darkInfo = Color(0xFF93C5FD);
  static const Color darkInfoContainer = Color(0xFF1A2A3A);
  static const Color darkOnInfoContainer = Color(0xFFBFDBFE);
  static const Color darkNeutralContainer = Color(0xFF2A2A32);
  static const Color darkCriticalContainer = Color(0xFF3A1A1A);
  static const Color darkPillBackground = Color(0xFF2C2868);

  /// Theme-aware heading color so light text is used on dark surfaces.
  /// Uses [AppColors] tokens (not Material defaults) so contrast holds even
  /// when a screen is pumped without [AppTheme].
  static Color headingOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkOnSurface
      : headingTextColor;

  /// Theme-aware secondary text with enough contrast in light and dark mode.
  static Color mutedOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkOnSurfaceVariant
      : mutedTextColor;

  /// Theme-aware card/sheet surface.
  static Color cardOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkSurface : white;

  /// Theme-aware page background.
  static Color pageOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkScaffold
      : surfaceContainerLow;

  /// Theme-aware border that stays visible on light and dark surfaces.
  static Color borderOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkOutlineVariant
      : border;

  /// Chip / soft fill with readable contrast against [pageOf] / [cardOf].
  static Color secondaryContainerOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF2F3540)
      : secondaryContainer;

  // ── Semantic pairs (always use matching bg + fg together) ──────────────
  // accentOf / onAccentOf — accent wells, splash, pro banners
  // primaryFillOf / onPrimaryFillOf — filled buttons & selected chips
  // primaryTextOf / linkOf — brand text/icons/links on page/card surfaces
  // Never paint [primaryFillOf] as a foreground; use [primaryTextOf]/[linkOf].

  /// Accent fill (splash, banners, accent wells). Pair with [onAccentOf].
  static Color accentOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkPrimary : primary;

  /// Foreground on [accentOf] fills (≥ AA).
  static Color onAccentOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkOnPrimary : onPrimary;

  /// Filled button / selected-chip background. Pair with [onPrimaryFillOf].
  /// Never use as text/icon color — use [primaryTextOf] / [linkOf].
  static Color primaryFillOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkPrimaryContainer
      : primaryContainer;

  /// Foreground on [primaryFillOf] (≥ AA).
  static Color onPrimaryFillOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkOnPrimaryContainer
      : onPrimary;

  /// Brand text/icon on page/card surfaces (≥ AA). Not a fill token.
  static Color primaryTextOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkPrimary : primary;

  /// Link / action text on surfaces. Alias of [primaryTextOf].
  static Color linkOf(BuildContext context) => primaryTextOf(context);

  /// @Deprecated — prefer [onPrimaryFillOf] (on fills) or [onAccentOf] (on accent).
  /// Kept as an alias of [onPrimaryFillOf] for call sites already on primary fills.
  static Color onPrimaryOf(BuildContext context) => onPrimaryFillOf(context);

  /// Theme-aware success text/icon (≥ AA on light and dark surfaces).
  /// Prefer this over [success] when painting labels/icons on cards/pages.
  static Color successOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkSuccess
      : onSuccessContainer;

  /// Theme-aware warning text/icon (≥ AA on light and dark surfaces).
  /// Prefer this over [warning] when painting labels/icons on cards/pages.
  static Color warningOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkWarning
      : onWarningContainer;

  /// Theme-aware info text/icon (≥ AA on light and dark surfaces).
  static Color infoOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkInfo
      : onInfoContainer;

  /// Soft surface for icon wells / empty-state discs.
  static Color softSurfaceOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkNeutralContainer
      : surfaceContainerLow;

  /// Soft selected-chip fill paired with [accentOf] (replaces light-only
  /// [primaryFixed] in dark mode).
  static Color primaryFixedOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkPillBackground
      : primaryFixed;

  /// Ambient auth glow (replaces light-only [gradientColor] in dark mode).
  static Color ambientGlowOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkPrimary.withValues(alpha: 0.14)
      : gradientColor;

  /// Quick-action tile fills — soft in light, neutral wells in dark.
  static Color quickActionBlueOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkNeutralContainer
      : quickActionBlue;

  static Color quickActionOrangeOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkWarningContainer
      : quickActionOrange;

  static Color quickActionSkyOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkInfoContainer
      : quickActionSky;

  static Color quickActionGrayOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkNeutralContainer
      : quickActionGray;

  static Color quickActionInviteIconOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkWarning
      : quickActionInviteIcon;

  static Color quickActionTaskIconOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkInfo
      : quickActionTaskIcon;

  /// Brand-safe palette for generated team/workspace avatar fills.
  /// Each entry keeps ≥ 4.5:1 for the better of white / [onSurface] when
  /// composited at 0.85 opacity over a white underlay (light mode).
  static const List<Color> teamAvatarPalette = [
    primaryContainer,
    tertiaryContainer,
    secondary,
    info,
    Color(0xFF0B5F58), // teal (darkened for AA)
    Color(0xFF6D28D9), // violet (darkened for AA)
    Color(0xFF92400E), // amber brown (darkened for AA)
    Color(0xFFBE185D), // rose
  ];

  /// Picks a palette fill for [seed] (name) at the usual 0.85 avatar opacity.
  static Color teamAvatarFill(String seed, {double opacity = 0.85}) {
    if (seed.isEmpty) {
      return teamAvatarPalette.first.withValues(alpha: opacity);
    }
    final index = seed.hashCode.abs() % teamAvatarPalette.length;
    return teamAvatarPalette[index].withValues(alpha: opacity);
  }

  static double _contrastRatio(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    final lighter = la > lb ? la : lb;
    final darker = la > lb ? lb : la;
    return (lighter + 0.05) / (darker + 0.05);
  }

  /// Foreground that contrasts with an arbitrary background (avatar initials).
  ///
  /// Composites [background] over [underlay] first (so 0.85-alpha avatar fills
  /// are judged against the real card/page), then picks white or [onSurface]
  /// by higher WCAG contrast — not a fixed luminance cutoff.
  static Color contrastingOn(
    Color background, {
    Color underlay = white,
  }) {
    final effective = Color.alphaBlend(background, underlay);
    final whiteRatio = _contrastRatio(white, effective);
    final darkRatio = _contrastRatio(onSurface, effective);
    return whiteRatio >= darkRatio ? white : onSurface;
  }

  /// Theme-aware soft info banner fill.
  static Color infoContainerOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkInfoContainer
      : infoContainer;

  /// Theme-aware text/icon on [infoContainerOf].
  static Color onInfoContainerOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkOnInfoContainer
      : onInfoContainer;

  /// Theme-aware soft warning banner fill.
  static Color warningContainerOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkWarningContainer
      : warningContainer;

  /// Theme-aware text/icon on [warningContainerOf].
  static Color onWarningContainerOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkOnWarningContainer
      : onWarningContainer;

  /// Theme-aware soft success banner fill.
  static Color successContainerOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkSuccessContainer
      : successContainer;

  /// Theme-aware text/icon on [successContainerOf].
  static Color onSuccessContainerOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkOnSuccessContainer
      : onSuccessContainer;

  /// Soft accent pill / empty-state icon well.
  static Color pillOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkPillBackground
      : pillBackground;

  /// Soft selected-assignee / chip tint of the theme accent.
  static Color accentSoftOf(BuildContext context) =>
      accentOf(context).withValues(alpha: 0.16);

  /// Field fill that sits slightly inset from a card/sheet.
  static Color fieldOf(BuildContext context) => pageOf(context);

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

  // Task card palette.
  static const Color taskOverdue = Color(0xFFC8102E);
  static const Color taskOverdueSurface = Color(0xFFFFF3F4);
  static const Color taskOverdueContainer = Color(0xFFFFDDE2);
  static const Color taskOverdueBorder = Color(0xFFF8CDD3);
  static const Color taskOverdueBar = Color(0xFFE11D48);
  static const Color taskHigh = Color(0xFF9A4A07);
  static const Color taskHighContainer = Color(0xFFFDEBD3);
  static const Color taskHighBar = Color(0xFFF59E0B);
  static const Color taskMedium = Color(0xFF3F2FC8);
  static const Color taskMediumContainer = Color(0xFFE9E6FD);
  static const Color taskMediumBar = Color(0xFF8B7FE8);
  static const Color taskLow = Color(0xFF166534);
  static const Color taskLowContainer = Color(0xFFDCF5E3);
  static const Color taskLowBar = Color(0xFF22A447);
  static const Color taskCardBorder = Color(0xFFE6E3F0);
  static const Color taskCardShadow = Color(0x0F2D1ACE);

  static bool _isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color taskOverdueOf(BuildContext context) =>
      _isDark(context) ? darkError : taskOverdue;

  static Color taskOverdueSurfaceOf(BuildContext context) =>
      _isDark(context) ? const Color(0xFF2A1C20) : taskOverdueSurface;

  static Color taskOverdueContainerOf(BuildContext context) =>
      _isDark(context) ? const Color(0xFF4A2229) : taskOverdueContainer;

  static Color taskOverdueBorderOf(BuildContext context) =>
      _isDark(context) ? const Color(0xFF5C2B33) : taskOverdueBorder;

  static Color taskCardBorderOf(BuildContext context) =>
      _isDark(context) ? darkOutlineVariant : taskCardBorder;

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

  /// Documented fg/bg token pairs that must meet WCAG AA in both themes.
  static List<AppColorContrastPair> contrastPairs(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const [
        AppColorContrastPair(
          name: 'dark onSurface / surface',
          foreground: darkOnSurface,
          background: darkSurface,
        ),
        AppColorContrastPair(
          name: 'dark onSurfaceVariant / surface',
          foreground: darkOnSurfaceVariant,
          background: darkSurface,
        ),
        AppColorContrastPair(
          name: 'primaryTextOf / surface (dark)',
          foreground: darkPrimary,
          background: darkSurface,
        ),
        AppColorContrastPair(
          name: 'linkOf / surface (dark)',
          foreground: darkPrimary,
          background: darkSurface,
        ),
        AppColorContrastPair(
          name: 'onAccentOf / accentOf (dark)',
          foreground: darkOnPrimary,
          background: darkPrimary,
        ),
        AppColorContrastPair(
          name: 'onPrimaryFillOf / primaryFillOf (dark)',
          foreground: darkOnPrimaryContainer,
          background: darkPrimaryContainer,
        ),
        AppColorContrastPair(
          name: 'dark error / surface',
          foreground: darkError,
          background: darkSurface,
        ),
        AppColorContrastPair(
          name: 'dark onErrorContainer / errorContainer',
          foreground: darkOnErrorContainer,
          background: darkErrorContainer,
        ),
        AppColorContrastPair(
          name: 'dark warning / surface',
          foreground: darkWarning,
          background: darkSurface,
        ),
        AppColorContrastPair(
          name: 'dark onWarningContainer / warningContainer',
          foreground: darkOnWarningContainer,
          background: darkWarningContainer,
        ),
        AppColorContrastPair(
          name: 'dark info / surface',
          foreground: darkInfo,
          background: darkSurface,
        ),
        AppColorContrastPair(
          name: 'dark onInfoContainer / infoContainer',
          foreground: darkOnInfoContainer,
          background: darkInfoContainer,
        ),
        AppColorContrastPair(
          name: 'dark onSuccessContainer / successContainer',
          foreground: darkOnSuccessContainer,
          background: darkSuccessContainer,
        ),
        AppColorContrastPair(
          name: 'darkSuccess / surface (successOf dark)',
          foreground: darkSuccess,
          background: darkSurface,
        ),
        AppColorContrastPair(
          name: 'darkWarning / surface (warningOf dark)',
          foreground: darkWarning,
          background: darkSurface,
        ),
        AppColorContrastPair(
          name: 'darkInfo / surface (infoOf dark)',
          foreground: darkInfo,
          background: darkSurface,
        ),
        AppColorContrastPair(
          name: 'dark critical chip',
          foreground: darkError,
          background: darkCriticalContainer,
        ),
        AppColorContrastPair(
          name: 'dark low-priority chip',
          foreground: darkOnSurfaceVariant,
          background: darkNeutralContainer,
        ),
        AppColorContrastPair(
          name: 'dark onSurface / scaffold',
          foreground: darkOnSurface,
          background: darkScaffold,
        ),
        AppColorContrastPair(
          name: 'white / primaryContainer',
          foreground: white,
          background: primaryContainer,
        ),
      ];
    }

    return const [
      AppColorContrastPair(
        name: 'onSurface / white',
        foreground: onSurface,
        background: white,
      ),
      AppColorContrastPair(
        name: 'onSurfaceVariant / white',
        foreground: onSurfaceVariant,
        background: white,
      ),
      AppColorContrastPair(
        name: 'heading / surfaceContainerLow',
        foreground: headingTextColor,
        background: surfaceContainerLow,
      ),
      AppColorContrastPair(
        name: 'muted / surfaceContainerLow',
        foreground: mutedTextColor,
        background: surfaceContainerLow,
      ),
      AppColorContrastPair(
        name: 'onAccentOf / accentOf (light)',
        foreground: onPrimary,
        background: primary,
      ),
      AppColorContrastPair(
        name: 'onPrimaryFillOf / primaryFillOf (light)',
        foreground: onPrimary,
        background: primaryContainer,
      ),
      AppColorContrastPair(
        name: 'primaryTextOf / white (light)',
        foreground: primary,
        background: white,
      ),
      AppColorContrastPair(
        name: 'linkOf / white (light)',
        foreground: primary,
        background: white,
      ),
      AppColorContrastPair(
        name: 'onPrimaryFixed / primaryFixed',
        foreground: onPrimaryFixed,
        background: primaryFixed,
      ),
      AppColorContrastPair(
        name: 'onErrorContainer / errorContainer',
        foreground: onErrorContainer,
        background: errorContainer,
      ),
      AppColorContrastPair(
        name: 'onWarningContainer / warningContainer',
        foreground: onWarningContainer,
        background: warningContainer,
      ),
      AppColorContrastPair(
        name: 'onInfoContainer / infoContainer',
        foreground: onInfoContainer,
        background: infoContainer,
      ),
      AppColorContrastPair(
        name: 'onSuccessContainer / successContainer',
        foreground: onSuccessContainer,
        background: successContainer,
      ),
      AppColorContrastPair(
        name: 'onSuccessContainer / white (successOf light)',
        foreground: onSuccessContainer,
        background: white,
      ),
      AppColorContrastPair(
        name: 'onWarningContainer / white (warningOf light)',
        foreground: onWarningContainer,
        background: white,
      ),
      AppColorContrastPair(
        name: 'onInfoContainer / white (infoOf light)',
        foreground: onInfoContainer,
        background: white,
      ),
      AppColorContrastPair(
        name: 'error / white',
        foreground: error,
        background: white,
      ),
      AppColorContrastPair(
        name: 'outline / white',
        foreground: outline,
        background: white,
        minRatio: 3.0,
      ),
    ];
  }
}

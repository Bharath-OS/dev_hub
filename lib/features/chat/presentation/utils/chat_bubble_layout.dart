import 'dart:math' as math;

import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:material_ui/material_ui.dart';

/// Width constraints for chat bubbles across phone, tablet and desktop.
class ChatBubbleLayout {
  ChatBubbleLayout._();

  /// Phone bubbles stay within ~75% so long URLs / images cannot clip the
  /// conversation viewport while scrolling.
  static const double _phoneFraction = 0.75;
  static const double _tabletMax = 420;
  static const double _desktopMax = 480;
  static const double _tabletBreakpoint = 768;
  static const double _desktopBreakpoint = 1280;

  /// Preferred bubble width, never wider than the usable viewport.
  static double maxContentWidth(
    BuildContext context, {
    double extraHorizontalInset = 0,
  }) {
    final media = MediaQuery.of(context);
    final usable =
        media.size.width -
        media.padding.horizontal -
        (AppSpacing.md * 2) -
        extraHorizontalInset;
    final width = media.size.width;
    final preferred = width >= _desktopBreakpoint
        ? _desktopMax
        : width >= _tabletBreakpoint
        ? _tabletMax
        : width * _phoneFraction;
    return math.max(120, math.min(preferred, usable));
  }

  /// Horizontal inset for outgoing bubbles so they do not span edge-to-edge.
  static double outgoingSideInset(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= _tabletBreakpoint) return 120;
    // Keep room for the bubble body on narrow phones.
    return math.min(56, width * 0.12);
  }
}

import 'package:material_ui/material_ui.dart';

/// Width constraints for chat bubbles across phone, tablet and desktop.
class ChatBubbleLayout {
  ChatBubbleLayout._();

  static const double _phoneFraction = 0.82;
  static const double _tabletMax = 420;
  static const double _desktopMax = 480;
  static const double _tabletBreakpoint = 768;
  static const double _desktopBreakpoint = 1280;

  static double maxContentWidth(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= _desktopBreakpoint) return _desktopMax;
    if (width >= _tabletBreakpoint) return _tabletMax;
    return width * _phoneFraction;
  }

  /// Horizontal inset for outgoing bubbles so they do not span edge-to-edge.
  static double outgoingSideInset(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width >= _tabletBreakpoint ? 120 : 56;
  }
}
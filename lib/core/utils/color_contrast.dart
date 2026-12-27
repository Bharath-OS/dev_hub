import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// WCAG relative luminance for an sRGB [Color].
double relativeLuminance(Color color) {
  double channel(double c) {
    final v = c / 255.0;
    return v <= 0.03928
        ? v / 12.92
        : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  }

  final r = channel(color.r * 255.0);
  final g = channel(color.g * 255.0);
  final b = channel(color.b * 255.0);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

/// Contrast ratio between [a] and [b] (WCAG). Always >= 1.0.
double contrastRatio(Color a, Color b) {
  final l1 = relativeLuminance(a);
  final l2 = relativeLuminance(b);
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

bool meetsWcagAaContrast(
  Color foreground,
  Color background, {
  double min = 4.5,
}) {
  return contrastRatio(foreground, background) >= min;
}

import 'dart:math' as math;

import 'package:dev_hub/core/constants/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _luminance(Color color) {
  double channel(double value) {
    return value <= 0.03928
        ? value / 12.92
        : math.pow((value + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel(color.r) +
      0.7152 * channel(color.g) +
      0.0722 * channel(color.b);
}

double _contrast(Color a, Color b) {
  final lighter = math.max(_luminance(a), _luminance(b));
  final darker = math.min(_luminance(a), _luminance(b));
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test('light theme keeps readable surface and container contrast', () {
    final scheme = AppTheme.appTheme.colorScheme;
    expect(_contrast(scheme.onSurface, scheme.surface), greaterThanOrEqualTo(4.5));
    expect(
      _contrast(scheme.onSurfaceVariant, scheme.surface),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrast(scheme.onPrimaryContainer, scheme.primaryContainer),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('dark theme keeps readable surface and container contrast', () {
    final scheme = AppTheme.darkTheme.colorScheme;
    expect(_contrast(scheme.onSurface, scheme.surface), greaterThanOrEqualTo(4.5));
    expect(
      _contrast(scheme.onSurfaceVariant, scheme.surface),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrast(scheme.onPrimaryContainer, scheme.primaryContainer),
      greaterThanOrEqualTo(4.5),
    );
  });
}

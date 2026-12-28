import 'dart:math' as math;

import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _relativeLuminance(Color color) {
  double channel(double srgb) {
    return srgb <= 0.04045
        ? srgb / 12.92
        : math.pow((srgb + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel(color.r) +
      0.7152 * channel(color.g) +
      0.0722 * channel(color.b);
}

double _contrastRatio(Color foreground, Color background) {
  final l1 = _relativeLuminance(foreground);
  final l2 = _relativeLuminance(background);
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  for (final dark in [false, true]) {
    testWidgets(
      'assignee chip colors meet WCAG AA 4.5:1 (${dark ? 'dark' : 'light'})',
      (tester) async {
        late Color fg;
        late Color bg;
        await tester.pumpWidget(
          MaterialApp(
            theme: dark ? AppTheme.darkTheme : AppTheme.appTheme,
            home: Builder(
              builder: (context) {
                fg = AppColors.headingOf(context);
                bg = AppColors.secondaryContainerOf(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        expect(
          _contrastRatio(fg, bg),
          greaterThanOrEqualTo(4.5),
          reason: 'fg=$fg bg=$bg ratio=${_contrastRatio(fg, bg)}',
        );
      },
    );
  }
}

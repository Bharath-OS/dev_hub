import 'dart:math' as math;

import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/theme.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_priority_styles.dart';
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

double contrastRatio(Color a, Color b) {
  final lighter = math.max(_luminance(a), _luminance(b));
  final darker = math.min(_luminance(a), _luminance(b));
  return (lighter + 0.05) / (darker + 0.05);
}

bool _isDarkSurface(Color color) => _luminance(color) < 0.25;

void main() {
  group('AppColors contrast token pairs', () {
    for (final brightness in Brightness.values) {
      final pairs = AppColors.contrastPairs(brightness);
      for (final pair in pairs) {
        test('${brightness.name}: ${pair.name} >= ${pair.minRatio}', () {
          final ratio = contrastRatio(pair.foreground, pair.background);
          expect(
            ratio,
            greaterThanOrEqualTo(pair.minRatio),
            reason:
                '${pair.name} contrast $ratio < ${pair.minRatio} '
                '(fg=${pair.foreground.toARGB32().toRadixString(16)} '
                'bg=${pair.background.toARGB32().toRadixString(16)})',
          );
        });
      }
    }
  });

  test('light theme ColorScheme keeps readable surface contrast', () {
    final scheme = AppTheme.appTheme.colorScheme;
    expect(contrastRatio(scheme.onSurface, scheme.surface), greaterThanOrEqualTo(4.5));
    expect(
      contrastRatio(scheme.onSurfaceVariant, scheme.surface),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrastRatio(scheme.onPrimaryContainer, scheme.primaryContainer),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('dark theme ColorScheme keeps readable surface contrast', () {
    final scheme = AppTheme.darkTheme.colorScheme;
    expect(contrastRatio(scheme.onSurface, scheme.surface), greaterThanOrEqualTo(4.5));
    expect(
      contrastRatio(scheme.onSurfaceVariant, scheme.surface),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrastRatio(scheme.onPrimaryContainer, scheme.primaryContainer),
      greaterThanOrEqualTo(4.5),
    );
    expect(_isDarkSurface(scheme.surface), isTrue);
    expect(_isDarkSurface(AppTheme.darkTheme.scaffoldBackgroundColor), isTrue);
  });

  test('dark priority chip styles meet WCAG AA label contrast', () {
    for (final priority in TaskPriority.values) {
      final style = TaskPriorityStyles.resolveForBrightness(
        priority,
        Brightness.dark,
      );
      expect(
        contrastRatio(style.accent, style.background),
        greaterThanOrEqualTo(4.5),
        reason: '${priority.name} dark chip',
      );
      expect(_isDarkSurface(style.background), isTrue);
    }
  });

  test('light priority chip styles meet WCAG AA label contrast', () {
    for (final priority in TaskPriority.values) {
      final style = TaskPriorityStyles.resolveForBrightness(
        priority,
        Brightness.light,
      );
      expect(
        contrastRatio(style.accent, style.background),
        greaterThanOrEqualTo(4.5),
        reason: '${priority.name} light chip',
      );
    }
  });
}

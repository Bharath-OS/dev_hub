import 'dart:math' as math;

import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _relativeLuminance(Color c) {
  double channel(double v) {
    return v <= 0.03928
        ? v / 12.92
        : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double _contrastRatio(Color a, Color b) {
  final l1 = _relativeLuminance(a);
  final l2 = _relativeLuminance(b);
  final lighter = l1 > l2 ? l1 : l2;
  final darker = l1 > l2 ? l2 : l1;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test('snackbarSuccess / onSnackbarSuccess meet WCAG AA 4.5:1', () {
    expect(
      _contrastRatio(AppColors.snackbarSuccess, AppColors.onSnackbarSuccess),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('snackbarInfo / onSnackbarInfo meet WCAG AA 4.5:1', () {
    expect(
      _contrastRatio(AppColors.snackbarInfo, AppColors.onSnackbarInfo),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('error / onError snackbar colors meet WCAG AA 4.5:1', () {
    expect(
      _contrastRatio(AppColors.error, AppColors.onError),
      greaterThanOrEqualTo(4.5),
    );
  });

  test(
    'legacy success + white is below AA (documents why snackbar token exists)',
    () {
      expect(_contrastRatio(AppColors.success, AppColors.white), lessThan(4.5));
    },
  );

  test(
    'legacy info + white is below AA (documents why snackbarInfo token exists)',
    () {
      expect(_contrastRatio(AppColors.info, AppColors.white), lessThan(4.5));
    },
  );
}

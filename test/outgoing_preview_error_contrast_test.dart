import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/theme.dart';
import 'package:dev_hub/core/utils/color_contrast.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('errorOf meets WCAG AA on light and dark theme surfaces', () {
    final lightSurface = AppTheme.appTheme.colorScheme.surface;
    final darkSurface = AppTheme.darkTheme.colorScheme.surface;

    expect(darkSurface, const Color(0xFF1C1B22));
    expect(
      contrastRatio(AppColors.error, lightSurface),
      greaterThanOrEqualTo(4.5),
    );
    // AppColors.error on dark surface is the regression (≈2.64:1).
    expect(
      contrastRatio(AppColors.error, darkSurface),
      lessThan(4.5),
    );
    expect(
      contrastRatio(AppColors.errorDark, darkSurface),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('errorOf follows theme brightness', (tester) async {
    late Color lightError;
    late Color darkError;
    await tester.pumpWidget(
      Theme(
        data: AppTheme.appTheme,
        child: Builder(
          builder: (context) {
            lightError = AppColors.errorOf(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(AppTheme.appTheme.brightness, Brightness.light);
    expect(lightError, AppColors.error);

    await tester.pumpWidget(
      Theme(
        data: AppTheme.darkTheme,
        child: Builder(
          builder: (context) {
            darkError = AppColors.errorOf(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(AppTheme.darkTheme.brightness, Brightness.dark);
    expect(darkError, AppColors.errorDark);
  });

  testWidgets('errorContainerOf / onErrorContainerOf follow brightness', (
    tester,
  ) async {
    late Color lightContainer;
    late Color lightOn;
    late Color darkContainer;
    late Color darkOn;
    await tester.pumpWidget(
      Theme(
        data: AppTheme.appTheme,
        child: Builder(
          builder: (context) {
            lightContainer = AppColors.errorContainerOf(context);
            lightOn = AppColors.onErrorContainerOf(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(lightContainer, AppColors.errorContainer);
    expect(lightOn, AppColors.onErrorContainer);

    await tester.pumpWidget(
      Theme(
        data: AppTheme.darkTheme,
        child: Builder(
          builder: (context) {
            darkContainer = AppColors.errorContainerOf(context);
            darkOn = AppColors.onErrorContainerOf(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(darkContainer, AppColors.errorContainerDark);
    expect(darkOn, AppColors.onErrorContainerDark);
  });
}

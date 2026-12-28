import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/utils/color_contrast.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('appSnackColors contrast', () {
    test('error / success / info meet WCAG AA 4.5:1', () {
      for (final kind in AppSnackKind.values) {
        final colors = appSnackColors(kind);
        expect(
          meetsWcagAaContrast(colors.foreground, colors.background),
          isTrue,
          reason:
              '$kind snackbar contrast was '
              '${contrastRatio(colors.foreground, colors.background).toStringAsFixed(2)}',
        );
      }
    });
  });

  group('resend cooldown label contrast', () {
    testWidgets('heading token on card surface meets 4.5:1 light and dark', (
      tester,
    ) async {
      for (final brightness in Brightness.values) {
        late Color foreground;
        late Color background;
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(
              brightness: brightness,
              colorScheme: ColorScheme.fromSeed(
                seedColor: AppColors.primary,
                brightness: brightness,
              ),
            ),
            home: Builder(
              builder: (context) {
                foreground = AppColors.headingOf(context);
                background = AppColors.cardOf(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        expect(
          meetsWcagAaContrast(foreground, background),
          isTrue,
          reason:
              'Resend cooldown ($brightness) contrast was '
              '${contrastRatio(foreground, background).toStringAsFixed(2)}',
        );
      }
    });
  });
}

import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/layout/fab_scroll_padding.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('fabListBottomPadding clears FAB height + margin', (
    tester,
  ) async {
    late double withFab;
    late double withoutFab;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            withFab = fabListBottomPadding(context);
            withoutFab = fabListBottomPadding(context, hasFab: false);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(withFab, greaterThanOrEqualTo(AppHeights.fabHeight + AppSpacing.md));
    expect(withoutFab, lessThan(withFab));
  });
}

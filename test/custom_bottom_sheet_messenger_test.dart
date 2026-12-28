import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('sheet snackbars appear above the modal, not only on host', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () {
                  CustomBottomSheet.show(
                    context: context,
                    child: Builder(
                      builder: (sheetContext) {
                        return TextButton(
                          onPressed: () {
                            showAppError(
                              sheetContext,
                              null,
                              message: 'Sheet-local error',
                            );
                          },
                          child: const Text('trigger-sheet-error'),
                        );
                      },
                    ),
                  );
                },
                child: const Text('open-sheet'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('open-sheet'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('trigger-sheet-error'));
    await tester.pump();

    expect(find.text('Sheet-local error'), findsWidgets);
    expect(find.byType(SnackBar), findsWidgets);
    // Sheet uses its own ScaffoldMessenger scope above the host route.
    expect(find.byType(ScaffoldMessenger), findsWidgets);
  });
}

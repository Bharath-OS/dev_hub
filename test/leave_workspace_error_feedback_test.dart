import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Widget-level coverage that leave/delete-style failure paths surface via
/// the shared snackbar helper (used by workspace list/detail listeners).
void main() {
  testWidgets('leave failure path shows mapped error snackbar', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () => showAppError(
                  context,
                  PermissionFailure(),
                  message: 'Could not leave workspace',
                ),
                child: const Text('leave-fail'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('leave-fail'));
    await tester.pump();

    expect(find.text('Could not leave workspace'), findsOneWidget);
    expect(
      tester.widget<SnackBar>(find.byType(SnackBar)).backgroundColor,
      AppColors.error,
    );
  });

  testWidgets('leave success path shows success snackbar', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () => showAppSuccess(context, 'Left workspace'),
                child: const Text('leave-ok'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('leave-ok'));
    await tester.pump();

    expect(find.text('Left workspace'), findsOneWidget);
    expect(
      tester.widget<SnackBar>(find.byType(SnackBar)).backgroundColor,
      AppColors.onSuccessContainer,
    );
  });
}

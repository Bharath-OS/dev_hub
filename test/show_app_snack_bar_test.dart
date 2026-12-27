import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('showAppError surfaces mapped failure text', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () => showAppError(context, PermissionFailure()),
                child: const Text('fail'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('fail'));
    await tester.pump();

    expect(find.textContaining('permission'), findsOneWidget);
    final snack = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(snack.backgroundColor, AppColors.error);
  });

  testWidgets('showAppSuccess uses success colors', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () => showAppSuccess(context, 'Saved'),
                child: const Text('ok'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('ok'));
    await tester.pump();

    expect(find.text('Saved'), findsOneWidget);
    final snack = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(snack.backgroundColor, AppColors.onSuccessContainer);
  });

  testWidgets('showAppError prefers explicit message over raw error', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () => showAppError(
                  context,
                  Exception('raw dump'),
                  message: 'Could not leave workspace',
                ),
                child: const Text('fail'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('fail'));
    await tester.pump();

    expect(find.text('Could not leave workspace'), findsOneWidget);
    expect(find.textContaining('raw dump'), findsNothing);
  });
}

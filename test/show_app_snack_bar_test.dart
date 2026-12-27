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
    expect(snack.backgroundColor, AppColors.success);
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

  testWidgets(
    'showAppFeedbackOnMessenger works after the route that captured it pops',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => Scaffold(
                          body: Builder(
                            builder: (inner) {
                              return TextButton(
                                onPressed: () {
                                  final captured = ScaffoldMessenger.of(inner);
                                  Navigator.of(inner).pop();
                                  showAppFeedbackOnMessenger(
                                    captured,
                                    'Ended after pop',
                                    kind: AppSnackKind.error,
                                  );
                                },
                                child: const Text('pop-fail'),
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                  child: const Text('open'),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('pop-fail'));
      await tester.pumpAndSettle();

      expect(find.text('Ended after pop'), findsOneWidget);
    },
  );
}

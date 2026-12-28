import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Phone-width (390) coverage: success after leaving a detail route must use
/// the root/host messenger so the snack is not cleared with the popped route.
void main() {
  testWidgets(
    'showAppSuccessSurvivingPop shows Task deleted after pop at 390px',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              return Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (detailContext) {
                            return Scaffold(
                              appBar: AppBar(title: const Text('Task Details')),
                              body: Center(
                                child: TextButton(
                                  onPressed: () {
                                    showAppSuccessSurvivingPop(
                                      detailContext,
                                      'Task deleted',
                                    );
                                    Navigator.of(detailContext).pop();
                                  },
                                  child: const Text('Delete'),
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                    child: const Text('Open detail'),
                  ),
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Open detail'));
      await tester.pumpAndSettle();
      expect(find.text('Task Details'), findsOneWidget);

      await tester.tap(find.text('Delete'));
      await tester.pump(); // pop + schedule post-frame
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(find.text('Open detail'), findsOneWidget);
      expect(find.text('Task deleted'), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
    },
  );
}

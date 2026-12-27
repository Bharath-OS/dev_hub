import 'package:dev_hub/features/task_management/presentation/task_detail_close_guard.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('TaskDetailCloseGuard only pops once', () {
    final guard = TaskDetailCloseGuard();
    var pops = 0;
    void pop() => pops++;

    expect(
      guard.closeOnce(mounted: true, isCurrent: true, canPop: true, pop: pop),
      isTrue,
    );
    expect(
      guard.closeOnce(mounted: true, isCurrent: true, canPop: true, pop: pop),
      isFalse,
    );
    expect(pops, 1);
    expect(guard.isClosing, isTrue);
  });

  test('TaskDetailCloseGuard skips when route is not current', () {
    final guard = TaskDetailCloseGuard();
    var pops = 0;
    expect(
      guard.closeOnce(
        mounted: true,
        isCurrent: false,
        canPop: true,
        pop: () => pops++,
      ),
      isFalse,
    );
    expect(pops, 0);
  });

  testWidgets('navigator stack: two close attempts leave previous route intact', (
    tester,
  ) async {
    final guard = TaskDetailCloseGuard();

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
                            appBar: AppBar(title: const Text('detail')),
                            body: Center(
                              child: TextButton(
                                onPressed: () {
                                  void attemptClose() {
                                    final route = ModalRoute.of(detailContext);
                                    guard.closeOnce(
                                      mounted: detailContext.mounted,
                                      isCurrent:
                                          route == null || route.isCurrent,
                                      canPop: Navigator.of(
                                        detailContext,
                                      ).canPop(),
                                      pop: () =>
                                          Navigator.of(detailContext).pop(),
                                    );
                                  }

                                  // Mimic delete success + live-null both firing.
                                  attemptClose();
                                  attemptClose();
                                },
                                child: const Text('close-twice'),
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                  child: const Text('open-detail'),
                ),
              ),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('open-detail'));
    await tester.pumpAndSettle();
    expect(find.text('detail'), findsOneWidget);

    await tester.tap(find.text('close-twice'));
    await tester.pumpAndSettle();

    expect(find.text('open-detail'), findsOneWidget);
    expect(find.text('detail'), findsNothing);
  });
}

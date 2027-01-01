import 'package:dev_hub/features/task_management/presentation/widgets/task_completion_celebration.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shows confetti and removes it after the burst', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: TextButton(
                onPressed: () => TaskCompletionCelebration.show(context),
                child: const Text('Complete'),
              ),
            );
          },
        ),
      ),
    );

    expect(find.byKey(TaskCompletionCelebration.overlayKey), findsNothing);

    await tester.tap(find.text('Complete'));
    await tester.pump();
    expect(find.byKey(TaskCompletionCelebration.overlayKey), findsOneWidget);

    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(find.byKey(TaskCompletionCelebration.overlayKey), findsNothing);
  });

  testWidgets('a new completion replaces the confetti already playing', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: TextButton(
                onPressed: () => TaskCompletionCelebration.show(context),
                child: const Text('Complete'),
              ),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('Complete'));
    await tester.pump();
    expect(find.byKey(TaskCompletionCelebration.overlayKey), findsOneWidget);

    await tester.tap(find.text('Complete'));
    await tester.pump();
    expect(find.byKey(TaskCompletionCelebration.overlayKey), findsOneWidget);

    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(find.byKey(TaskCompletionCelebration.overlayKey), findsNothing);
  });
}

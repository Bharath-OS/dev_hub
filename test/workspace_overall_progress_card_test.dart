import 'package:dev_hub/features/workspace/domain/workspace_task_progress.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_overall_progress_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows empty state when there are no tasks', (tester) async {
    const progress = WorkspaceTaskProgress(
      totalCount: 0,
      doneCount: 0,
      inReviewCount: 0,
      inProgressCount: 0,
      todoCount: 0,
      ratio: 0,
      inReviewWeight: 0.5,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: WorkspaceOverallProgressCard(progress: progress),
        ),
      ),
    );

    expect(find.text('No tasks yet'), findsOneWidget);
    expect(find.text('%'), findsNothing);
  });

  testWidgets('shows percent when tasks exist', (tester) async {
    const progress = WorkspaceTaskProgress(
      totalCount: 4,
      doneCount: 2,
      inReviewCount: 1,
      inProgressCount: 1,
      todoCount: 0,
      ratio: 0.625,
      inReviewWeight: 0.5,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: WorkspaceOverallProgressCard(progress: progress),
        ),
      ),
    );

    expect(find.text('63'), findsOneWidget);
    expect(find.text('2 of 4 tasks done'), findsOneWidget);
  });
}
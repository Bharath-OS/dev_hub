import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_progress_header.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('milestone strip exposes labeled Milestones entry', (
    tester,
  ) async {
    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WorkspaceProgressHeader(
            hasMilestone: true,
            milestoneName: 'Sprint 12',
            progress: 0.4,
            remainingTasks: 3,
            onViewAll: () => opened = true,
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('entry-workspace-milestones')), findsOneWidget);
    expect(find.text('Milestones'), findsOneWidget);
    expect(find.byIcon(Icons.flag_outlined), findsOneWidget);

    await tester.tap(find.byKey(const Key('entry-workspace-milestones')));
    await tester.pump();
    expect(opened, isTrue);
  });
}

import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_view_toggle.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/tasks_feature_entry_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TaskViewToggle entry points', () {
    testWidgets('shows List and Kanban labels with icons', (tester) async {
      var board = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TaskViewToggle(
              board: board,
              onChanged: (value) => board = value,
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('task-view-list')), findsOneWidget);
      expect(find.byKey(const Key('task-view-kanban')), findsOneWidget);
      expect(find.text('List'), findsOneWidget);
      expect(find.text('Kanban'), findsOneWidget);
      expect(find.byIcon(Icons.view_list_rounded), findsOneWidget);
      expect(find.byIcon(Icons.view_kanban_rounded), findsOneWidget);

      await tester.tap(find.byKey(const Key('task-view-kanban')));
      await tester.pump();
      expect(board, isTrue);
    });
  });

  group('TasksFeatureEntryBar', () {
    testWidgets('Milestones action is labeled and invokes callback', (
      tester,
    ) async {
      var opened = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppBar(
              actions: [
                TasksFeatureEntryBar(onMilestonesTap: () => opened = true),
              ],
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('entry-milestones')), findsOneWidget);
      expect(find.text('Milestones'), findsOneWidget);
      expect(find.byIcon(Icons.flag_outlined), findsOneWidget);

      await tester.tap(find.byKey(const Key('entry-milestones')));
      await tester.pump();
      expect(opened, isTrue);
    });

    testWidgets('uses AppColors tokens for label color', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppBar(
              actions: [TasksFeatureEntryBar(onMilestonesTap: () {})],
            ),
          ),
        ),
      );

      final label = tester.widget<Text>(find.text('Milestones'));
      expect(label.style?.color, AppColors.primary);
    });
  });
}

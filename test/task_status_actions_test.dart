import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_status_actions.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TaskStatusActions', () {
    testWidgets('shows start work when task is todo', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TaskStatusActions(
              status: TaskStatus.created,
              enabled: true,
              onTransition: (_) {},
            ),
          ),
        ),
      );

      expect(find.text('Start work'), findsOneWidget);
      expect(find.text('Mark completed'), findsNothing);
    });

    testWidgets('shows mark completed when in progress', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TaskStatusActions(
              status: TaskStatus.inProgress,
              enabled: true,
              onTransition: (_) {},
            ),
          ),
        ),
      );

      expect(find.text('Submit for review'), findsNothing);
      expect(find.text('Mark completed'), findsOneWidget);
    });

    testWidgets('invokes callback on primary action tap', (tester) async {
      TaskStatus? chosen;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TaskStatusActions(
              status: TaskStatus.created,
              enabled: true,
              onTransition: (s) => chosen = s,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Start work'));
      await tester.pump();
      expect(chosen, TaskStatus.started);
    });

    testWidgets('primary action label uses onPrimary for contrast', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TaskStatusActions(
              status: TaskStatus.created,
              enabled: true,
              onTransition: (_) {},
            ),
          ),
        ),
      );

      final label = tester.widget<Text>(find.text('Start work'));
      expect(label.style?.color, AppColors.onPrimary);
    });

    testWidgets('disables completion and explains an open pull request', (
      tester,
    ) async {
      TaskStatus? chosen;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TaskStatusActions(
              status: TaskStatus.inProgress,
              enabled: true,
              completionBlocked: true,
              onTransition: (status) => chosen = status,
            ),
          ),
        ),
      );

      final complete = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(complete.onPressed, isNull);
      expect(
        find.text(TaskStatusWorkflow.openPullRequestCompletionNote),
        findsOneWidget,
      );

      await tester.tap(find.text('Mark started'));
      await tester.pump();
      expect(chosen, TaskStatus.started);
    });

    testWidgets('disables actions when not enabled', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: TaskStatusActions(
              status: TaskStatus.created,
              enabled: false,
              onTransition: _noop,
            ),
          ),
        ),
      );

      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
    });
  });
}

void _noop(TaskStatus _) {}
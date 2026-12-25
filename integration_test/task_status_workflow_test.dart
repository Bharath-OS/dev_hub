import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_status_actions.dart';
import 'package:dev_hub/features/task_management/providers/tasks_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_issue_repository.dart';
import 'helpers/task_provider_overrides.dart';
import 'helpers/test_fixtures.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('task status workflow integration', () {
    testWidgets('moves a task through valid statuses via TasksNotifier', (
      tester,
    ) async {
      final task = IntegrationFixtures.task();
      final repo = FakeIssueRepository([
        FakeIssueRepository.fromTask(task),
      ]);
      final key = teamTasksKey(
        workspaceId: IntegrationFixtures.workspaceId,
        teamId: IntegrationFixtures.teamId.toString(),
      );

      late ProviderContainer container;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [...taskTestOverrides(repo)],
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                container = ProviderScope.containerOf(context);
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      await tester.pump();

      final notifier = container.read(tasksProvider(key).notifier);
      notifier.state = TasksState(tasks: [task]);
      await notifier.transitionTaskStatus(
        TransitionTaskStatusParams(
          task: task,
          targetStatus: TaskStatus.started,
          owner: 'acme',
          repo: 'dev-hub',
          workspaceId: IntegrationFixtures.workspaceId,
          teamId: IntegrationFixtures.teamId.toString(),
        ),
      );
      await tester.pump();

      var state = container.read(tasksProvider(key));
      expect(state.tasks.single.status, TaskStatus.started);

      await notifier.transitionTaskStatus(
        TransitionTaskStatusParams(
          task: state.tasks.single,
          targetStatus: TaskStatus.completed,
          owner: 'acme',
          repo: 'dev-hub',
          workspaceId: IntegrationFixtures.workspaceId,
          teamId: IntegrationFixtures.teamId.toString(),
        ),
      );
      await tester.pump();

      state = container.read(tasksProvider(key));
      expect(state.tasks.single.status, TaskStatus.completed);
      expect(state.error, isNull);
    });

    testWidgets('blocks illegal created → completed transitions', (tester) async {
      final task = IntegrationFixtures.task();
      final repo = FakeIssueRepository([
        FakeIssueRepository.fromTask(task),
      ]);
      final key = teamTasksKey(
        workspaceId: IntegrationFixtures.workspaceId,
        teamId: IntegrationFixtures.teamId.toString(),
      );

      late ProviderContainer container;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [...taskTestOverrides(repo)],
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                container = ProviderScope.containerOf(context);
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      await tester.pump();

      container.read(tasksProvider(key).notifier).state =
          TasksState(tasks: [task]);
      final ok = await container.read(tasksProvider(key).notifier).transitionTaskStatus(
            TransitionTaskStatusParams(
              task: task,
              targetStatus: TaskStatus.completed,
              owner: 'acme',
              repo: 'dev-hub',
              workspaceId: IntegrationFixtures.workspaceId,
              teamId: IntegrationFixtures.teamId.toString(),
            ),
          );
      expect(ok, isFalse);
      final state = container.read(tasksProvider(key));
      expect(state.tasks.single.status, TaskStatus.created);
      expect(state.error, contains('Cannot move'));
    });

    testWidgets('TaskStatusActions offers reopen for done tasks only', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TaskStatusActions(
              status: TaskStatus.completed,
              enabled: true,
              onTransition: (_) {},
            ),
          ),
        ),
      );
      expect(find.byType(FilledButton), findsOneWidget);
      expect(find.text('Reopen'), findsOneWidget);
      expect(
        TaskStatusWorkflow.canTransition(
          TaskStatus.created,
          TaskStatus.completed,
        ),
        isFalse,
      );
      expect(
        TaskStatusWorkflow.canTransition(
          TaskStatus.completed,
          TaskStatus.started,
        ),
        isTrue,
      );
    });
  });
}
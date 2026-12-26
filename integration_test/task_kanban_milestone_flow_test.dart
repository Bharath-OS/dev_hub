import 'package:dev_hub/features/milestone/domain/entity/milestone_entity.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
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

  group('task kanban milestone QA flow', () {
    testWidgets('create task then advance through workflow columns', (
      tester,
    ) async {
      final repo = FakeIssueRepository();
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
      final created = await notifier.createTask(
        CreateIssueParams(
          title: 'QA flow task',
          description: '',
          workspaceId: IntegrationFixtures.workspaceId,
          teamId: IntegrationFixtures.teamId.toString(),
          owner: 'acme',
          repo: 'dev-hub',
          state: TaskStatusWorkflow.firestoreStateFor(TaskStatus.created),
          assignees: const ['dev'],
          createGitHubIssue: false,
        ),
      );
      expect(created, isTrue);
      var task = container.read(tasksProvider(key)).tasks.single;
      expect(task.status, TaskStatus.created);

      for (final target in [
        TaskStatus.started,
        TaskStatus.inProgress,
        TaskStatus.completed,
      ]) {
        final ok = await notifier.transitionTaskStatus(
          TransitionTaskStatusParams(
            task: task,
            targetStatus: target,
            owner: 'acme',
            repo: 'dev-hub',
            workspaceId: IntegrationFixtures.workspaceId,
            teamId: IntegrationFixtures.teamId.toString(),
          ),
        );
        expect(ok, isTrue);
        task = container.read(tasksProvider(key)).tasks.single;
        expect(task.status, target);
      }
    });

    testWidgets('milestone progress reflects closed issue counts', (
      tester,
    ) async {
      MilestoneEntity milestone = MilestoneEntity(
        id: 'm1',
        workspaceId: IntegrationFixtures.workspaceId,
        title: 'Sprint 1',
        description: '',
        state: 'open',
        openIssueCount: 1,
        closedIssueCount: 0,
        owner: 'acme',
        repo: 'dev-hub',
        createdBy: 'u',
        createdAt: DateTime.utc(2026, 1, 1),
        updatedAt: DateTime.utc(2026, 1, 1),
      );
      expect(milestone.progress, 0);

      milestone = milestone.copyWith(openIssueCount: 0, closedIssueCount: 1);
      expect(milestone.progress, 1);
    });
  });
}

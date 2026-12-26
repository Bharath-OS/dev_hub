import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/providers/tasks_provider.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_announcement_entity.dart';
import 'package:dev_hub/features/workspace/presentation/providers/workspace_hub_providers.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_hub/workspace_hub_overview_tab.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_issue_repository.dart';
import 'helpers/mock_auth_bloc.dart';
import 'helpers/task_provider_overrides.dart';
import 'helpers/test_fixtures.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('workspace hub overview reflects aggregated task progress', (
    tester,
  ) async {
    // AuthBloc is required by WorkspaceStakeholdersQuickEntry in the overview.
    final auth = mockAuthenticatedAuthBloc();
    final team = IntegrationFixtures.team();
    final done = IntegrationFixtures.task(
      id: 't-done',
      status: TaskStatus.completed,
    );
    final inProgress = IntegrationFixtures.task(
      id: 't-ip',
      status: TaskStatus.inProgress,
    );
    final repo = FakeIssueRepository([
      FakeIssueRepository.fromTask(done),
      FakeIssueRepository.fromTask(inProgress),
    ]);

    final key = teamTasksKey(
      workspaceId: IntegrationFixtures.workspaceId,
      teamId: team.id.toString(),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...taskTestOverrides(repo),
          workspaceAnnouncementsProvider.overrideWith(
            (ref, workspaceId) =>
                Stream.value(const <WorkspaceAnnouncementEntity>[]),
          ),
        ],
        child: BlocProvider<AuthBloc>.value(
          value: auth,
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  final container = ProviderScope.containerOf(context);
                  container.read(tasksProvider(key).notifier).state =
                      TasksState(tasks: [done, inProgress]);
                  container
                      .read(teamTaskCountsProvider.notifier)
                      .setCount(key, 2);
                });
                return WorkspaceHubOverviewTab(
                  workspace: IntegrationFixtures.workspace(),
                  teams: [team],
                  userId: 'admin-1',
                  githubUsername: 'dev',
                  activeMilestone: null,
                  remainingOpen: 0,
                  onViewMilestones: () {},
                  onCreateTeam: () {},
                );
              },
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // completed + inProgress => (1 + 0.5*1) / 2 = 75%
    expect(find.text('75'), findsOneWidget);
    expect(find.text('1 of 2 tasks done'), findsOneWidget);
  });
}

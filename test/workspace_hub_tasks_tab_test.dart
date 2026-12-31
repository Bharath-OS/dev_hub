import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_list_tile.dart';
import 'package:dev_hub/features/task_management/providers/tasks_provider.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/domain/workspace_focus_tasks.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_hub/workspace_hub_tasks_tab.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeTasks extends TasksNotifier {
  _FakeTasks(super.teamKey, this.tasks);
  final List<TasksEntity> tasks;

  @override
  TasksState build() => TasksState(tasks: tasks);
}

TasksEntity _task(
  String id, {
  int teamId = 7,
  int? dueIn,
  int created = 1,
  TaskStatus status = TaskStatus.created,
  TaskPriority priority = TaskPriority.medium,
}) {
  final now = DateTime.now();
  return TasksEntity(
    id: id,
    title: id,
    description: '',
    assignees: const [],
    priority: priority,
    workspaceId: 'ws',
    teamId: teamId,
    status: status,
    createdAt: DateTime(2026, 1, created),
    dueDate: dueIn == null
        ? null
        : DateTime(now.year, now.month, now.day + dueIn),
  );
}

TeamModel _team(int id, String name) => TeamModel(
  id: id,
  workspaceId: 'ws',
  orgName: 'acme',
  name: name,
  description: '',
  avatarUrl: '',
  githubTeamSlug: name.toLowerCase(),
  githubRepoName: 'app',
  githubRepoFullName: 'acme/app',
  createdAt: DateTime.utc(2026),
  updatedAt: DateTime.utc(2026),
  membersIds: const ['1', '2'],
  teamLeadIds: const ['1'],
  privacy: 'closed',
  permission: 'push',
  memberCount: 2,
  repoCount: 1,
);

List<String> _ids(List<TasksEntity> tasks) => tasks.map((t) => t.id).toList();

Future<void> _pump(
  WidgetTester tester,
  List<TasksEntity> tasks, {
  String userId = '1',
  List<TeamModel>? teams,
}) async {
  tester.view.physicalSize = const Size(400, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final resolvedTeams = teams ?? [_team(7, 'Platform')];
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        for (final team in resolvedTeams)
          tasksProvider(
            teamTasksKey(workspaceId: 'ws', teamId: team.id.toString()),
          ).overrideWith(
            () => _FakeTasks(
              teamTasksKey(workspaceId: 'ws', teamId: team.id.toString()),
              tasks.where((task) => task.teamId == team.id).toList(),
            ),
          ),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: WorkspaceHubTasksTab(
            workspace: WorkspaceEntity(
              id: 'ws',
              name: 'Test',
              description: '',
              avatarUrl: '',
              orgId: '1',
              repositoryName: 'acme/app',
              githubOrgLogin: 'acme',
              adminId: '1',
            ),
            teams: resolvedTeams,
            githubUsername: 'user$userId',
            userId: userId,
          ),
        ),
      ),
    ),
  );
}

List<String> _shown(WidgetTester tester) => _ids(
  tester
      .widgetList<TaskListTile>(find.byType(TaskListTile))
      .map((t) => t.task)
      .toList(),
);

void main() {
  final tasks = [
    _task('later', dueIn: 9),
    _task('done', dueIn: -20, status: TaskStatus.completed),
    _task('soon', dueIn: 1, priority: TaskPriority.critical),
    _task('late', dueIn: -2),
    _task('latest', dueIn: -5, priority: TaskPriority.low),
    _task('undated-old', created: 1),
    _task('undated-new', created: 9),
  ];

  test('groups open tasks and keeps completed tasks', () {
    final groups = WorkspaceTaskGroups.from(tasks);
    expect(_ids(groups.overdue), ['latest', 'late']);
    expect(_ids(groups.upcoming), [
      'soon',
      'later',
      'undated-new',
      'undated-old',
    ]);
    expect(_ids(groups.completed), ['done']);
  });

  test('team filter keeps only that team', () {
    final groups = WorkspaceTaskGroups.from([
      _task('platform', teamId: 7, dueIn: 1),
      _task('mobile', teamId: 8, dueIn: 2),
    ], teamId: 8);
    expect(_ids(groups.upcoming), ['mobile']);
    expect(groups.overdue, isEmpty);
  });

  testWidgets('groups overdue, upcoming, and completed tasks', (tester) async {
    await _pump(tester, tasks);
    expect(_shown(tester), [
      'latest',
      'late',
      'soon',
      'later',
      'undated-new',
      'undated-old',
      'done',
    ]);
    expect(find.text('Overdue'), findsWidgets);
    expect(find.text('Upcoming'), findsOneWidget);
    expect(find.text('Completed'), findsWidgets);
    expect(find.text('Platform'), findsWidgets);
    expect(find.text('Sort'), findsNothing);
    expect(find.text('All teams'), findsOneWidget);
    expect(find.byTooltip('Create task'), findsOneWidget);
  });

  testWidgets('filters the list to the chosen team', (tester) async {
    await _pump(
      tester,
      [
        _task('platform-open', teamId: 7, dueIn: 1),
        _task('mobile-open', teamId: 8, dueIn: 2),
        _task('mobile-done', teamId: 8, status: TaskStatus.completed),
      ],
      teams: [_team(7, 'Platform'), _team(8, 'Mobile')],
    );

    expect(_shown(tester), ['platform-open', 'mobile-open', 'mobile-done']);
    expect(find.text('Platform'), findsWidgets);
    expect(find.text('Mobile'), findsWidgets);

    await tester.tap(find.text('All teams'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mobile').last);
    await tester.pumpAndSettle();

    expect(_shown(tester), ['mobile-open', 'mobile-done']);
    expect(find.text('platform-open'), findsNothing);
  });

  testWidgets('keeps the team filter when nothing is overdue', (tester) async {
    await _pump(tester, [_task('soon', dueIn: 1)], userId: '2');
    expect(find.text('Overdue'), findsNothing);
    expect(find.text('All teams'), findsOneWidget);
    expect(find.byTooltip('Create task'), findsNothing);
  });

  testWidgets('shows completed tasks instead of an all-caught-up state', (
    tester,
  ) async {
    await _pump(tester, [_task('done', status: TaskStatus.completed)]);
    expect(find.text('All caught up'), findsNothing);
    expect(find.text('Completed'), findsWidgets);
    expect(find.text('done'), findsOneWidget);
  });
}

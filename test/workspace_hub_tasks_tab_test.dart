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
    teamId: 7,
    status: status,
    createdAt: DateTime(2026, 1, created),
    dueDate: dueIn == null
        ? null
        : DateTime(now.year, now.month, now.day + dueIn),
  );
}

List<String> _ids(List<TasksEntity> tasks) => tasks.map((t) => t.id).toList();

Future<void> _pump(
  WidgetTester tester,
  List<TasksEntity> tasks, {
  String userId = '1',
}) async {
  tester.view.physicalSize = const Size(400, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final team = TeamModel(
    id: 7,
    workspaceId: 'ws',
    orgName: 'acme',
    name: 'Platform',
    description: '',
    avatarUrl: '',
    githubTeamSlug: 'platform',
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
  final key = teamTasksKey(workspaceId: 'ws', teamId: '7');
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        tasksProvider(key).overrideWith(() => _FakeTasks(key, tasks)),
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
            teams: [team],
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

  test('selects five open tasks by earliest due date', () {
    expect(_ids(WorkspaceFocusTasks.select(tasks)), [
      'latest',
      'late',
      'soon',
      'later',
      'undated-new',
    ]);
  });

  test('sorting reorders the same selection', () {
    final byPriority = WorkspaceFocusTasks.select(
      tasks,
      sort: WorkspaceTaskSort.priority,
    );
    expect(byPriority.first.id, 'soon');
    expect(byPriority.last.id, 'latest');
    expect(_ids(byPriority), isNot(contains('undated-old')));
    expect(
      WorkspaceFocusTasks.select(
        tasks,
        sort: WorkspaceTaskSort.newest,
      ).first.id,
      'undated-new',
    );
  });

  testWidgets('groups overdue and upcoming tasks without a progress header', (
    tester,
  ) async {
    await _pump(tester, tasks);
    expect(_shown(tester), ['latest', 'late', 'soon', 'later', 'undated-new']);
    expect(find.text('Overdue'), findsNWidgets(3));
    expect(find.text('Upcoming'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.textContaining('complete'), findsNothing);
    expect(find.byTooltip('Create task'), findsOneWidget);

    await tester.tap(find.text('Sort'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Newest'));
    await tester.pumpAndSettle();
    expect(_shown(tester)[2], 'undated-new');
  });

  testWidgets('keeps Sort when nothing is overdue; hides create for members', (
    tester,
  ) async {
    await _pump(tester, [_task('soon', dueIn: 1)], userId: '2');
    expect(find.text('Overdue'), findsNothing);
    expect(find.text('Sort'), findsOneWidget);
    expect(find.byTooltip('Create task'), findsNothing);
  });

  testWidgets('shows an empty state when every task is done', (tester) async {
    await _pump(tester, [_task('done', status: TaskStatus.completed)]);
    expect(find.text('All caught up'), findsOneWidget);
  });
}

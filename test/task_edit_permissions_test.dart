import 'dart:async';

import 'package:dev_hub/core/constants/theme.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/routing/app_route_extras.dart';
import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/domain/repository/github_app_repository.dart';
import 'package:dev_hub/features/github_app/domain/usecases/github_app_usecases.dart';
import 'package:dev_hub/features/github_app/presentation/providers/github_app_providers.dart';
import 'package:dev_hub/features/membership/bloc/watch_members_bloc/watch_members_bloc.dart';
import 'package:dev_hub/features/membership/data/model/member_model.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/membership/domain/usecases/get_workspace_members_usecase.dart';
import 'package:dev_hub/features/milestone/bloc/watch_milestones_bloc/watch_milestones_bloc.dart';
import 'package:dev_hub/features/task_management/data/datasource/issue_remote_datasource.dart';
import 'package:dev_hub/features/task_management/data/datasource/task_activity_datasource.dart';
import 'package:dev_hub/features/task_management/data/models/issue_model.dart';
import 'package:dev_hub/features/task_management/data/models/task_activity_model.dart';
import 'package:dev_hub/features/task_management/domain/repository/issue_repository.dart';
import 'package:dev_hub/features/task_management/domain/usecases/issue_usecases.dart';
import 'package:dev_hub/features/task_management/domain/usecases/transition_task_status_usecase.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:dev_hub/features/task_management/presentation/create_task_bottom_sheet.dart';
import 'package:dev_hub/features/task_management/presentation/my_tasks_screen.dart';
import 'package:dev_hub/features/task_management/presentation/task_detail_screen.dart';
import 'package:dev_hub/features/task_management/presentation/task_permissions.dart';
import 'package:dev_hub/features/task_management/presentation/team_tasks_screen.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_kanban_board.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_list_tile.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_status_actions.dart';
import 'package:dev_hub/features/task_management/providers/live_task_provider.dart';
import 'package:dev_hub/features/task_management/providers/my_tasks_provider.dart';
import 'package:dev_hub/features/task_management/providers/task_activity_provider.dart';
import 'package:dev_hub/features/task_management/providers/tasks_provider.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/teams_management/domain/repository/teams_repository_interface.dart';
import 'package:dev_hub/features/teams_management/domain/usecases/get_teams_use_case.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/providers/workspace_card_stats_provider.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_hub/workspace_hub_tasks_tab.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockWorkspaceBloc extends Mock implements WorkspaceBloc {}

class _MockMilestonesBloc extends Mock implements WatchMilestonesBloc {}

const _dev = 2;
const _lead = 3;
const _admin = 1;

String _login(int id) => 'user$id';

IssueModel _issue(
  String id,
  List<String> assignees, {
  String teamId = '7',
  String? dueDate,
}) => IssueModel(
  issueId: id,
  title: id,
  description: '',
  workspaceId: 'ws-1',
  teamId: teamId,
  createdAt: '2026-01-01',
  updatedAt: '2026-01-01',
  state: 'open',
  priority: 'medium',
  assignees: assignees,
  dueDate: dueDate,
);

final _mine = _issue('mine', [_login(_dev)]);
final _theirs = _issue('theirs', ['someone']);

TeamModel _team({int id = 7, List<String> members = const ['1', '2', '3']}) =>
    TeamModel(
      id: id,
      workspaceId: 'ws-1',
      orgName: 'acme',
      name: 'Team $id',
      description: '',
      avatarUrl: '',
      githubTeamSlug: 'team$id',
      githubRepoName: 'app',
      githubRepoFullName: 'acme/app',
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
      membersIds: members,
      teamLeadIds: const ['$_lead'],
      privacy: 'closed',
      permission: 'push',
      memberCount: 3,
      repoCount: 1,
    );

final _workspace = WorkspaceEntity(
  id: 'ws-1',
  name: 'Acme',
  orgId: 'org-1',
  githubOrgLogin: 'acme',
  repositoryName: 'acme/app',
  adminId: '$_admin',
);

MemberModel _member(
  int id, {
  String role = 'Developer',
  String workspaceId = 'ws-1',
  Map<String, String> teamRoles = const {},
}) => MemberModel(
  uid: '$id',
  memberName: 'Member $id',
  memberEmail: '',
  memberAvatarUrl: '',
  role: role,
  joinedAt: DateTime(2026),
  githubUsername: _login(id),
  workspaceId: workspaceId,
  invitedBy: null,
  teamIds: teamRoles.keys.toList(),
  teamRoles: teamRoles,
);

class _Issues extends Fake implements IssueRepository {
  _Issues(this.issues);
  final List<IssueModel> issues;
  final updates = <UpdateIssueParams>[];
  Completer<void>? gate;

  @override
  Future<Either<Failure, IssueModel>> updateIssue(
    UpdateIssueParams params,
  ) async {
    updates.add(params);
    return right(issues.firstWhere((i) => i.issueId == params.issueId));
  }

  @override
  Future<Either<Failure, List<IssueModel>>> getAllIssues(
    GetAllIssuesParams params,
  ) async => right(issues);

  @override
  Future<Either<Failure, List<IssueModel>>> getAssignedIssues(
    GetAssignedIssuesParams params,
  ) async {
    await gate?.future;
    return right(issues);
  }
}

class _AppRepo extends Fake implements GitHubAppRepository {
  @override
  Stream<GitHubAppInstallationEntity> watchInstallation(String workspaceId) =>
      Stream.value(const GitHubAppInstallationEntity());
}

class _Live extends Fake implements IssueRemoteDatasource {
  _Live(this.issues);
  final List<IssueModel> issues;

  @override
  Stream<IssueModel?> watchIssue({
    required String workspaceId,
    required String teamId,
    required String issueId,
  }) => Stream.value(issues.firstWhere((i) => i.issueId == issueId));
}

class _Activity extends Fake implements TaskActivityDatasource {
  @override
  Stream<List<TaskActivityModel>> watchActivities({
    required String workspaceId,
    required String teamId,
    required String issueId,
  }) => Stream.value(const []);
}

class _Teams extends Fake implements TeamsRepositoryInterface {
  _Teams(this.teams);
  final List<TeamEntity> teams;
  bool fail = false;

  @override
  Future<Either<Failure, Stream<List<TeamEntity>>>> getTeams({
    required String workspaceId,
    required String memberGithubId,
    String? memberUsername,
  }) async {
    if (fail) return left(Failure('offline'));
    return right(
      Stream.value(
        memberGithubId.isEmpty
            ? teams
            : teams
                  .where((t) => t.membersIds.contains(memberGithubId))
                  .toList(),
      ),
    );
  }
}

class _Members extends Fake implements GetWorkspaceMembersUseCase {
  _Members(this.byWorkspace);
  final Map<String, Stream<List<MemberEntity>>> byWorkspace;
  final requested = <String>[];

  @override
  Future<Either<Failure, Stream<List<MemberEntity>>>> call(
    String workspaceId,
  ) async {
    requested.add(workspaceId);
    return right(byWorkspace[workspaceId] ?? Stream.value(const []));
  }
}

class _Harness {
  _Harness({
    this.user = _dev,
    List<IssueModel>? issues,
    List<MemberEntity>? members,
    List<TeamEntity>? teams,
  }) : issues = _Issues(issues ?? [_mine, _theirs]),
       teams = _Teams(teams ?? [_team()]),
       members = _Members({
         'ws-1': Stream.value(members ?? [_member(_dev)]),
         'ws-2': Stream.value([_member(_dev, workspaceId: 'ws-2')]),
       });

  final int user;
  final _Issues issues;
  final _Teams teams;
  final _Members members;
  late final WatchMembersBloc membersBloc = WatchMembersBloc(members);
  late GoRouter router;

  Future<void> pump(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(500, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(membersBloc.close);

    final auth = _MockAuthBloc();
    when(() => auth.state).thenReturn(
      AuthSuccess(
        UserEntity(
          id: 'uid$user',
          githubId: user,
          githubUsername: _login(user),
          displayName: 'User',
          avatarUrl: null,
          email: 'u@example.com',
          currentOrganizationLogin: 'acme',
          subscription: null,
          createdAt: DateTime(2026),
          lastSeen: DateTime(2026),
        ),
      ),
    );
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());
    final workspace = _MockWorkspaceBloc();
    when(() => workspace.state).thenReturn(WorkspaceLoaded([_workspace]));
    when(() => workspace.stream).thenAnswer((_) => const Stream.empty());
    final milestones = _MockMilestonesBloc();
    when(() => milestones.state).thenReturn(
      const WatchMilestonesLoaded(milestones: [], workspaceId: 'ws-1'),
    );
    when(() => milestones.stream).thenAnswer((_) => const Stream.empty());

    router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(body: home),
        ),
        GoRoute(
          path: '/workspaces/:w/teams/:t/tasks/:id',
          builder: (_, state) {
            final extra = state.extra! as TaskDetailRouteExtra;
            return TaskDetailScreen(
              team: extra.team,
              task: extra.task,
              githubUsername: extra.githubUsername,
            );
          },
        ),
      ],
    );
    addTearDown(router.dispose);

    final app = _AppRepo();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          watchGitHubAppInstallationUseCaseProvider.overrideWithValue(
            WatchGitHubAppInstallationUseCase(app),
          ),
          syncTeamGitHubUseCaseProvider.overrideWithValue(
            SyncTeamGitHubUseCase(app),
          ),
          getAllIssuesUseCaseProvider.overrideWithValue(
            GetAllIssuesUseCase(issues),
          ),
          getAssignedIssuesUseCaseProvider.overrideWithValue(
            GetAssignedIssuesUseCase(issues),
          ),
          updateIssueUseCaseProvider.overrideWithValue(
            UpdateIssueUseCase(issues),
          ),
          transitionTaskStatusUseCaseProvider.overrideWithValue(
            TransitionTaskStatusUseCase(issues),
          ),
          issueRemoteDatasourceProvider.overrideWithValue(_Live(issues.issues)),
          taskActivityDatasourceProvider.overrideWithValue(_Activity()),
          getTeamsUseCaseProvider.overrideWithValue(GetTeamsUseCase(teams)),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>.value(value: auth),
            BlocProvider<WatchMembersBloc>.value(value: membersBloc),
            BlocProvider<WorkspaceBloc>.value(value: workspace),
            BlocProvider<WatchMilestonesBloc>.value(value: milestones),
          ],
          child: MaterialApp.router(
            theme: AppTheme.appTheme,
            routerConfig: router,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}

Finder _tile(String id) =>
    find.byWidgetPredicate((w) => w is TaskListTile && w.task.id == id);

Finder _menu(String id) =>
    find.descendant(of: _tile(id), matching: find.byTooltip('Task actions'));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _editAndSave(WidgetTester tester, Finder menu) async {
  await _tap(tester, menu);
  await _tap(tester, find.text('Edit').last);
  expect(find.text('Edit Task'), findsOneWidget);
  await _tap(tester, find.text('Save Changes'));
  expect(find.text('Edit Task'), findsNothing);
}

Widget _teamTasks({bool board = false}) => TeamTasksScreen(
  team: _team(),
  githubUsername: _login(_dev),
  initialBoardView: board,
);

Widget _hub(int user) => Consumer(
  builder: (context, ref, _) {
    final key = teamTasksKey(workspaceId: 'ws-1', teamId: '7');
    final state = ref.watch(tasksProvider(key));
    if (state.tasks.isEmpty && !state.isLoading) {
      Future.microtask(
        () => ref
            .read(tasksProvider(key).notifier)
            .loadTasks(owner: 'acme', repo: 'app'),
      );
    }
    return WorkspaceHubTasksTab(
      workspace: _workspace,
      teams: [_team()],
      githubUsername: _login(user),
      userId: '$user',
    );
  },
);

void main() {
  group('role checks', () {
    bool canEdit(MemberEntity me) => AccessControl.canEditOrCompleteTask(
      task: _theirs.toEntity(),
      team: _team(),
      githubId: '$_dev',
      githubUsername: _login(_dev),
      workspace: _workspace,
      members: [me],
    );

    test('team lead role applies only to that team', () {
      expect(canEdit(_member(_dev, teamRoles: {'7': 'Team Lead'})), isTrue);
      expect(
        canEdit(
          _member(
            _dev,
            role: 'Team Lead',
            teamRoles: {'7': 'Developer', '8': 'Team Lead'},
          ),
        ),
        isFalse,
      );
      expect(
        canEdit(
          _member(_dev, role: 'Team Lead', teamRoles: {'8': 'Team Lead'}),
        ),
        isFalse,
      );
    });

    test('legacy roles still work without per-team roles', () {
      expect(canEdit(_member(_dev, role: 'Team Lead')), isTrue);
      expect(canEdit(_member(_dev)), isFalse);
      expect(
        canEdit(
          _member(_dev, role: 'Workspace Admin', teamRoles: {'8': 'Developer'}),
        ),
        isTrue,
      );
    });

    test('roles from another workspace are ignored', () {
      expect(
        canEdit(_member(_dev, role: 'Team Lead', workspaceId: 'ws-2')),
        isFalse,
      );
    });

    test('a late update from a previous workspace is dropped', () async {
      final first = StreamController<List<MemberEntity>>();
      final bloc = WatchMembersBloc(
        _Members({
          'a': first.stream,
          'b': Stream.value([_member(_dev, workspaceId: 'b')]),
        }),
      );
      bloc.add(const WatchAllMembersEvent('a'));
      await pumpEventQueue();
      bloc.add(const WatchAllMembersEvent('b'));
      await pumpEventQueue();
      first.add([_member(_dev, workspaceId: 'a')]);
      await pumpEventQueue();
      expect((bloc.state as MembersLoaded).workspaceId, 'b');
      await first.close();
      await bloc.close();
    });

    test('my tasks drops the previous account\'s tasks', () async {
      final repo = _Issues([_mine, _theirs]);
      final container = ProviderContainer(
        overrides: [
          getAssignedIssuesUseCaseProvider.overrideWithValue(
            GetAssignedIssuesUseCase(repo),
          ),
        ],
      );
      addTearDown(container.dispose);
      final notifier = container.read(myTasksProvider.notifier);
      await notifier.load(githubUsername: _login(_dev));
      expect(container.read(myTasksProvider).tasks.single.id, 'mine');

      repo.gate = Completer();
      final next = notifier.load(githubUsername: 'someone');
      expect(container.read(myTasksProvider).tasks, isEmpty);
      repo.gate!.complete();
      await next;
      expect(container.read(myTasksProvider).tasks.single.id, 'theirs');
    });
  });

  group('Team Tasks', () {
    testWidgets('developer can edit only their own task', (tester) async {
      final h = _Harness();
      await h.pump(tester, _teamTasks());
      expect(_menu('theirs'), findsNothing);
      await _editAndSave(tester, _menu('mine'));
      expect(h.issues.updates.single.issueId, 'mine');
    });

    testWidgets('developer can move only their own Kanban card', (
      tester,
    ) async {
      await _Harness().pump(tester, _teamTasks(board: true));
      final board = tester.widget<TaskKanbanBoard>(
        find.byType(TaskKanbanBoard),
      );
      expect(board.canMove(_mine.toEntity()), isTrue);
      expect(board.canMove(_theirs.toEntity()), isFalse);
    });

    for (final user in [_lead, _admin]) {
      testWidgets('manager $user can edit any task', (tester) async {
        final h = _Harness(user: user);
        await h.pump(
          tester,
          TeamTasksScreen(team: _team(), githubUsername: _login(user)),
        );
        expect(_menu('mine'), findsOneWidget);
        await _editAndSave(tester, _menu('theirs'));
        expect(h.issues.updates.single.issueId, 'theirs');
      });
    }

    testWidgets('loads this workspace\'s roles and refreshes', (tester) async {
      final h = _Harness(
        members: [
          _member(_dev, teamRoles: {'7': 'Team Lead'}),
        ],
      );
      h.membersBloc.add(const WatchAllMembersEvent('ws-2'));
      await tester.pump();
      await h.pump(tester, _teamTasks());
      expect(h.members.requested, ['ws-2', 'ws-1']);
      expect(_menu('theirs'), findsOneWidget);
    });
  });

  group('workspace Tasks tab', () {
    testWidgets('developer cannot edit someone else\'s task', (tester) async {
      final h = _Harness();
      await h.pump(tester, _hub(_dev));
      expect(_menu('theirs'), findsNothing);

      await _tap(tester, _tile('theirs'));
      expect(find.byType(TaskDetailScreen), findsOneWidget);
      expect(find.byType(PopupMenuButton<String>), findsNothing);
      expect(find.byType(TaskStatusActions), findsNothing);

      h.router.pop();
      await tester.pumpAndSettle();
      await _tap(tester, _tile('mine'));
      expect(find.byType(TaskStatusActions), findsOneWidget);
      await _editAndSave(tester, find.byType(PopupMenuButton<String>));
      expect(h.issues.updates.single.issueId, 'mine');
    });

    for (final user in [_lead, _admin]) {
      testWidgets('manager $user can edit any task', (tester) async {
        final h = _Harness(user: user);
        await h.pump(tester, _hub(user));
        await _tap(tester, _tile('theirs'));
        expect(find.byType(TaskStatusActions), findsOneWidget);
        await _editAndSave(tester, find.byType(PopupMenuButton<String>));
        expect(h.issues.updates.single.issueId, 'theirs');
      });
    }
  });

  testWidgets('the edit form refuses to save someone else\'s task', (
    tester,
  ) async {
    final h = _Harness();
    await h.pump(
      tester,
      SingleChildScrollView(
        child: CreateTaskBottomSheet(team: _team(), task: _theirs.toEntity()),
      ),
    );
    await _tap(tester, find.text('Save Changes'));
    expect(h.issues.updates, isEmpty);
    expect(find.text(TaskPermissions.deniedMessage), findsOneWidget);
  });

  group('My Tasks', () {
    testWidgets('shows only assigned tasks and all are editable', (
      tester,
    ) async {
      final h = _Harness(
        issues: [
          _mine,
          _theirs,
          _issue('shared', ['ghost', _login(_dev)], teamId: '8'),
          _issue('orphan', [_login(_dev)], teamId: '99'),
        ],
        // The developer isn't listed on team 8.
        teams: [
          _team(),
          _team(id: 8, members: const ['1']),
        ],
      );
      await h.pump(tester, const MyTasksScreen());
      expect(find.byType(TaskListTile), findsNWidgets(2));
      expect(_tile('theirs'), findsNothing);
      expect(_menu('mine'), findsOneWidget);

      await _editAndSave(tester, _menu('shared'));
      expect(h.issues.updates.single.teamId, '8');
      expect(h.issues.updates.single.assignees, ['ghost', _login(_dev)]);

      await _tap(tester, find.byKey(const Key('task-view-kanban')));
      final board = tester.widget<TaskKanbanBoard>(
        find.byType(TaskKanbanBoard),
      );
      expect(board.tasks.every(board.canMove), isTrue);
    });

    testWidgets('keeps tasks editable when teams fail to load', (tester) async {
      final h = _Harness();
      h.teams.fail = true;
      await h.pump(tester, const MyTasksScreen());
      expect(_menu('mine'), findsOneWidget);

      h.teams.fail = false;
      await _editAndSave(tester, _menu('mine'));
      expect(h.issues.updates.single.issueId, 'mine');
    });

    testWidgets('overdue tasks can change their due date', (tester) async {
      final h = _Harness(
        issues: [
          _issue('late', [_login(_dev)], dueDate: '2025-01-10T00:00:00.000'),
        ],
      );
      await h.pump(tester, const MyTasksScreen());
      await _tap(tester, _menu('late'));
      await _tap(tester, find.text('Edit').last);
      await _tap(tester, find.text('Jan 10, 2025').last);
      expect(find.byType(DatePickerDialog), findsOneWidget);
    });
  });
}

import 'package:dev_hub/core/constants/theme.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/github_app/data/model/github_app_installation_model.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/domain/repository/github_app_repository.dart';
import 'package:dev_hub/features/github_app/domain/usecases/github_app_usecases.dart';
import 'package:dev_hub/features/github_app/presentation/providers/github_app_providers.dart';
import 'package:dev_hub/features/membership/bloc/watch_members_bloc/watch_members_bloc.dart';
import 'package:dev_hub/features/task_management/data/datasource/issue_remote_datasource.dart';
import 'package:dev_hub/features/task_management/data/datasource/task_activity_datasource.dart';
import 'package:dev_hub/features/task_management/data/models/issue_model.dart';
import 'package:dev_hub/features/task_management/data/models/task_activity_model.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/repository/issue_repository.dart';
import 'package:dev_hub/features/task_management/domain/task_delete_copy.dart';
import 'package:dev_hub/features/task_management/domain/usecases/issue_usecases.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:dev_hub/features/task_management/presentation/my_tasks_screen.dart';
import 'package:dev_hub/features/task_management/presentation/task_detail_screen.dart';
import 'package:dev_hub/features/task_management/presentation/team_tasks_screen.dart';
import 'package:dev_hub/features/task_management/providers/live_task_provider.dart';
import 'package:dev_hub/features/task_management/providers/my_tasks_provider.dart';
import 'package:dev_hub/features/task_management/providers/task_activity_provider.dart';
import 'package:dev_hub/features/task_management/providers/tasks_provider.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/teams_management/domain/repository/teams_repository_interface.dart';
import 'package:dev_hub/features/teams_management/domain/usecases/get_teams_use_case.dart';
import 'package:dev_hub/features/teams_management/params/team_params.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/providers/workspace_card_stats_provider.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockMembersBloc extends Mock implements WatchMembersBloc {}

class _MockWorkspaceBloc extends Mock implements WorkspaceBloc {}

IssueModel _issue({int? githubIssueNumber}) => IssueModel(
  issueId: 't1',
  title: 'Ship delete dialog',
  description: '',
  workspaceId: 'ws-1',
  teamId: '7',
  createdAt: DateTime.utc(2026, 1, 1).toIso8601String(),
  updatedAt: DateTime.utc(2026, 1, 1).toIso8601String(),
  githubIssueNumber: githubIssueNumber,
  state: 'open',
  priority: 'medium',
  assignees: const ['sam'],
);

TeamModel _team() => TeamModel(
  id: 7,
  workspaceId: 'ws-1',
  orgName: 'acme',
  name: 'Platform',
  description: '',
  avatarUrl: '',
  githubTeamSlug: 'platform',
  githubRepoName: 'app',
  githubRepoFullName: 'acme/app',
  createdAt: DateTime.utc(2026),
  updatedAt: DateTime.utc(2026),
  membersIds: const ['1'],
  teamLeadIds: const ['1'],
  privacy: 'closed',
  permission: 'push',
  memberCount: 1,
  repoCount: 1,
);

WorkspaceEntity _workspace() => WorkspaceEntity(
  id: 'ws-1',
  name: 'Acme',
  orgId: 'org-1',
  githubOrgLogin: 'acme',
  repositoryName: 'acme/app',
  adminId: '1',
);

UserEntity _user() => UserEntity(
  id: 'uid',
  githubId: 1,
  githubUsername: 'sam',
  displayName: 'Sam',
  avatarUrl: null,
  email: 'sam@example.com',
  currentOrganizationLogin: 'acme',
  subscription: null,
  createdAt: DateTime(2026),
  lastSeen: DateTime(2026),
);

class _IssuesRepo implements IssueRepository {
  _IssuesRepo(this.issues);
  final List<IssueModel> issues;

  @override
  Future<Either<Failure, IssueModel>> createIssue(CreateIssueParams params) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, IssueModel>> updateIssue(UpdateIssueParams params) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, void>> deleteIssue(DeleteIssueParams params) async =>
      right(null);

  @override
  Future<Either<Failure, IssueModel>> getIssue(GetIssueParams params) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, List<IssueModel>>> getAllIssues(
    GetAllIssuesParams params,
  ) async => right(issues);

  @override
  Future<Either<Failure, List<IssueModel>>> getAssignedIssues(
    GetAssignedIssuesParams params,
  ) async => right(issues);
}

class _AppRepo implements GitHubAppRepository {
  @override
  Stream<GitHubAppInstallationEntity> watchInstallation(String workspaceId) =>
      Stream.value(
        const GitHubAppInstallationModel(
          installationId: 1,
          accountLogin: 'acme',
          status: GitHubAppInstallationStatus.active,
          repositorySelection: 'all',
        ),
      );

  @override
  Future<Either<Failure, String>> prepareInstallUrl(String workspaceId) async =>
      right('');

  @override
  Future<Either<Failure, GitHubAppInstallationEntity>> refreshInstallation(
    String workspaceId,
  ) async => right(const GitHubAppInstallationModel());

  @override
  Future<Either<Failure, int>> syncTeam({
    required String workspaceId,
    required String teamId,
  }) async => right(0);
}

class _FakeIssueRemoteDatasource implements IssueRemoteDatasource {
  _FakeIssueRemoteDatasource(this.issue);
  final IssueModel issue;

  @override
  String newTaskId({required String workspaceId, required String teamId}) =>
      issue.issueId;

  @override
  Stream<IssueModel?> watchIssue({
    required String workspaceId,
    required String teamId,
    required String issueId,
  }) => Stream.value(issue);

  @override
  Future<IssueModel> createIssue({
    required String workspaceId,
    required String teamId,
    required IssueModel issue,
  }) => throw UnimplementedError();

  @override
  Future<void> deleteIssue({
    required String workspaceId,
    required String teamId,
    required String issueId,
  }) => throw UnimplementedError();

  @override
  Future<List<IssueModel>> getAllIssues({
    required String workspaceId,
    required String teamId,
  }) async => [issue];

  @override
  Future<List<IssueModel>> getAssignedIssues({
    required String githubUsername,
  }) async => [issue];

  @override
  Future<IssueModel> getIssue({
    required String workspaceId,
    required String teamId,
    required String issueId,
  }) async => issue;

  @override
  Future<IssueModel> updateIssue({
    required String workspaceId,
    required String teamId,
    required String issueId,
    required Map<String, dynamic> data,
  }) => throw UnimplementedError();
}

class _FakeActivityDatasource implements TaskActivityDatasource {
  @override
  Future<void> addActivity({
    required String workspaceId,
    required String teamId,
    required String issueId,
    required TaskActivityModel activity,
  }) async {}

  @override
  Stream<List<TaskActivityModel>> watchActivities({
    required String workspaceId,
    required String teamId,
    required String issueId,
  }) => Stream.value(const []);

  @override
  Future<List<TaskActivityModel>> fetchRecentActivities({
    required String workspaceId,
    required String teamId,
    required String issueId,
    int limit = 20,
  }) async => const [];
}

class _FakeTeamsRepo implements TeamsRepositoryInterface {
  _FakeTeamsRepo(this.teams);
  final List<TeamEntity> teams;

  @override
  Future<Either<Failure, Stream<List<TeamEntity>>>> getTeams({
    required String workspaceId,
    required String memberGithubId,
    String? memberUsername,
  }) async => right(Stream.value(teams));

  @override
  Future<Either<Failure, TeamEntity>> createTeam(TeamParams teamParams) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, void>> updateTeam({required TeamParams params}) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, String>> deleteTeam(TeamParams teamParams) =>
      throw UnimplementedError();
}

void _wireBlocs({
  required _MockAuthBloc auth,
  required _MockMembersBloc members,
  required _MockWorkspaceBloc workspace,
}) {
  when(() => auth.state).thenReturn(AuthSuccess(_user()));
  when(() => auth.stream).thenAnswer((_) => const Stream.empty());
  when(() => members.state).thenReturn(const MembersLoaded([]));
  when(() => members.stream).thenAnswer((_) => const Stream.empty());
  when(() => workspace.state).thenReturn(WorkspaceLoaded([_workspace()]));
  when(() => workspace.stream).thenAnswer((_) => const Stream.empty());
  registerFallbackValue(const WatchAllMembersEvent('ws-1'));
  when(() => members.add(any())).thenReturn(null);
}

Future<void> _openOverflowDelete(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.more_vert));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Delete').last);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    registerFallbackValue(const WatchAllMembersEvent('ws-1'));
  });

  test('shared copy: DevHub-only vs GitHub issue', () {
    final local = TasksEntity(
      id: 't1',
      title: 'Ship',
      description: '',
      assignees: const [],
      priority: TaskPriority.medium,
      workspaceId: 'ws',
      teamId: 1,
      createdAt: DateTime.utc(2026, 1, 1),
    );
    final linked = TasksEntity(
      id: 't1',
      title: 'Ship',
      description: '',
      assignees: const [],
      priority: TaskPriority.medium,
      workspaceId: 'ws',
      teamId: 1,
      createdAt: DateTime.utc(2026, 1, 1),
      githubIssueNumber: 12,
    );
    expect(
      taskDeleteDialogDescription(local),
      'This will permanently remove the task from DevHub. Continue?',
    );
    expect(
      taskDeleteDialogDescription(linked),
      contains('close the GitHub issue as not planned'),
    );
  });

  testWidgets('TaskDetailScreen delete dialog shows DevHub-only copy', (
    tester,
  ) async {
    final auth = _MockAuthBloc();
    final members = _MockMembersBloc();
    final workspace = _MockWorkspaceBloc();
    _wireBlocs(auth: auth, members: members, workspace: workspace);

    final issue = _issue();
    final team = _team();
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          issueRemoteDatasourceProvider.overrideWithValue(
            _FakeIssueRemoteDatasource(issue),
          ),
          taskActivityDatasourceProvider.overrideWithValue(
            _FakeActivityDatasource(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.appTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: auth),
              BlocProvider<WatchMembersBloc>.value(value: members),
              BlocProvider<WorkspaceBloc>.value(value: workspace),
            ],
            child: TaskDetailScreen(
              team: team,
              task: issue.toEntity(),
              githubUsername: 'sam',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await _openOverflowDelete(tester);
    expect(find.text('Delete Task'), findsOneWidget);
    expect(
      find.text('This will permanently remove the task from DevHub. Continue?'),
      findsOneWidget,
    );
  });

  testWidgets('TaskDetailScreen delete dialog shows GitHub issue copy', (
    tester,
  ) async {
    final auth = _MockAuthBloc();
    final members = _MockMembersBloc();
    final workspace = _MockWorkspaceBloc();
    _wireBlocs(auth: auth, members: members, workspace: workspace);

    final issue = _issue(githubIssueNumber: 7);
    final team = _team();
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          issueRemoteDatasourceProvider.overrideWithValue(
            _FakeIssueRemoteDatasource(issue),
          ),
          taskActivityDatasourceProvider.overrideWithValue(
            _FakeActivityDatasource(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.appTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: auth),
              BlocProvider<WatchMembersBloc>.value(value: members),
              BlocProvider<WorkspaceBloc>.value(value: workspace),
            ],
            child: TaskDetailScreen(
              team: team,
              task: issue.toEntity(),
              githubUsername: 'sam',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await _openOverflowDelete(tester);
    expect(
      find.textContaining('close the GitHub issue as not planned'),
      findsOneWidget,
    );
  });

  testWidgets('TeamTasksScreen delete dialog shows GitHub issue copy', (
    tester,
  ) async {
    final auth = _MockAuthBloc();
    final members = _MockMembersBloc();
    final workspace = _MockWorkspaceBloc();
    _wireBlocs(auth: auth, members: members, workspace: workspace);

    final issue = _issue(githubIssueNumber: 7);
    final team = _team();
    final repo = _AppRepo();
    final issues = _IssuesRepo([issue]);

    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          watchGitHubAppInstallationUseCaseProvider.overrideWithValue(
            WatchGitHubAppInstallationUseCase(repo),
          ),
          syncTeamGitHubUseCaseProvider.overrideWithValue(
            SyncTeamGitHubUseCase(repo),
          ),
          getAllIssuesUseCaseProvider.overrideWithValue(
            GetAllIssuesUseCase(issues),
          ),
          deleteIssueUseCaseProvider.overrideWithValue(
            DeleteIssueUseCase(issues),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.appTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: auth),
              BlocProvider<WatchMembersBloc>.value(value: members),
              BlocProvider<WorkspaceBloc>.value(value: workspace),
            ],
            child: TeamTasksScreen(team: team, githubUsername: 'sam'),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(find.text('Ship delete dialog'), findsOneWidget);
    await _openOverflowDelete(tester);
    expect(find.text('Delete Task'), findsOneWidget);
    expect(
      find.textContaining('close the GitHub issue as not planned'),
      findsOneWidget,
    );
  });

  testWidgets('MyTasksScreen delete dialog shows DevHub-only copy', (
    tester,
  ) async {
    final auth = _MockAuthBloc();
    final members = _MockMembersBloc();
    final workspace = _MockWorkspaceBloc();
    _wireBlocs(auth: auth, members: members, workspace: workspace);

    final issue = _issue();
    final team = _team();
    final issues = _IssuesRepo([issue]);

    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          getAssignedIssuesUseCaseProvider.overrideWithValue(
            GetAssignedIssuesUseCase(issues),
          ),
          getAllIssuesUseCaseProvider.overrideWithValue(
            GetAllIssuesUseCase(issues),
          ),
          deleteIssueUseCaseProvider.overrideWithValue(
            DeleteIssueUseCase(issues),
          ),
          getTeamsUseCaseProvider.overrideWithValue(
            GetTeamsUseCase(_FakeTeamsRepo([team])),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.appTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: auth),
              BlocProvider<WatchMembersBloc>.value(value: members),
              BlocProvider<WorkspaceBloc>.value(value: workspace),
            ],
            child: const MyTasksScreen(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(find.text('Ship delete dialog'), findsOneWidget);
    await _openOverflowDelete(tester);
    expect(find.text('Delete Task'), findsOneWidget);
    expect(
      find.text('This will permanently remove the task from DevHub. Continue?'),
      findsOneWidget,
    );
  });
}

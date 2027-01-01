import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/calls/presentation/screens/calls_tab_host.dart';
import 'package:dev_hub/features/task_management/data/models/issue_model.dart';
import 'package:dev_hub/features/task_management/domain/repository/issue_repository.dart';
import 'package:dev_hub/features/task_management/domain/usecases/issue_usecases.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:dev_hub/features/task_management/presentation/my_tasks_screen.dart';
import 'package:dev_hub/features/task_management/providers/my_tasks_provider.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/teams_management/domain/repository/teams_repository_interface.dart';
import 'package:dev_hub/features/teams_management/domain/usecases/get_teams_use_case.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_action_bloc/workspace_action_bloc.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/providers/workspace_card_stats_provider.dart';
import 'package:dev_hub/features/workspace/presentation/workspace.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/workspace_presentation_providers.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockWorkspaceBloc extends Mock implements WorkspaceBloc {}

class _MockWorkspaceActionBloc extends Mock implements WorkspaceActionBloc {}

class _FakeIssues implements IssueRepository {
  _FakeIssues(this.issues);
  final List<IssueModel> issues;

  @override
  Future<Either<Failure, List<IssueModel>>> getAssignedIssues(
    GetAssignedIssuesParams params,
  ) async => right(issues);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingTeams implements TeamsRepositoryInterface {
  final List<String> workspaceIds = [];

  @override
  Future<Either<Failure, Stream<List<TeamEntity>>>> getTeams({
    required String workspaceId,
    required String memberGithubId,
    String? memberUsername,
  }) async {
    workspaceIds.add(workspaceId);
    return right(
      Stream.value([
        TeamModel(
          id: workspaceId == 'Acme Workspace' ? 1 : 2,
          workspaceId: workspaceId,
          name: 'Team',
          description: '',
          avatarUrl: '',
          githubTeamSlug: 'team',
          githubRepoName: 'app',
          githubRepoFullName: 'acme/app',
          orgName: 'acme',
          privacy: 'closed',
          permission: 'push',
          memberCount: 1,
          repoCount: 1,
          createdAt: DateTime.utc(2026),
          updatedAt: DateTime.utc(2026),
          membersIds: const ['42'],
          teamLeadIds: const ['42'],
        ),
      ]),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

UserEntity _user() => UserEntity(
  id: 'uid-1',
  githubId: 42,
  githubUsername: 'ada',
  displayName: 'Ada',
  email: 'ada@example.com',
  avatarUrl: '',
  subscription: null,
  createdAt: DateTime(2026),
  lastSeen: DateTime(2026),
  currentOrganizationId: '1',
  currentOrganizationLogin: 'acme',
  currentRole: 'admin',
);

WorkspaceEntity _workspace(String id, String orgId, String login) =>
    WorkspaceEntity(
      id: id,
      name: id,
      orgId: orgId,
      githubOrgLogin: login,
      repositoryName: '$login/app',
      adminId: '42',
    );

void main() {
  late _MockAuthBloc auth;
  late _MockWorkspaceBloc workspace;
  late _MockWorkspaceActionBloc actions;
  final workspaces = [
    _workspace('Acme Workspace', '1', 'acme'),
    _workspace('Beta Workspace', '2', 'beta'),
  ];

  setUp(() {
    auth = _MockAuthBloc();
    workspace = _MockWorkspaceBloc();
    actions = _MockWorkspaceActionBloc();
    when(() => auth.state).thenReturn(AuthOrgAdminSuccess(_user()));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());
    when(() => workspace.state).thenReturn(WorkspaceLoaded(workspaces));
    when(() => workspace.stream).thenAnswer(
      (_) => Stream<WorkspaceState>.value(WorkspaceLoaded(workspaces)),
    );
    when(() => actions.state).thenReturn(WorkspaceActionInitial());
    when(() => actions.stream).thenAnswer((_) => const Stream.empty());
  });

  testWidgets('workspace list shows only the current organization', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      workspacePresentationScope(
        billingUid: 'uid-1',
        child: MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>.value(value: auth),
            BlocProvider<WorkspaceBloc>.value(value: workspace),
            BlocProvider<WorkspaceActionBloc>.value(value: actions),
          ],
          child: const MaterialApp(home: WorkspacePage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Acme Workspace'), findsOneWidget);
    expect(find.text('Beta Workspace'), findsNothing);
  });

  testWidgets('my tasks hides tasks from another organization', (tester) async {
    final issues = _FakeIssues([
      IssueModel(
        issueId: 'acme-task',
        title: 'Acme task',
        description: '',
        workspaceId: 'Acme Workspace',
        teamId: '1',
        createdAt: '2026-01-01',
        updatedAt: '2026-01-01',
        assignees: const ['ada'],
      ),
      IssueModel(
        issueId: 'beta-task',
        title: 'Beta task',
        description: '',
        workspaceId: 'Beta Workspace',
        teamId: '2',
        createdAt: '2026-01-01',
        updatedAt: '2026-01-01',
        assignees: const ['ada'],
      ),
    ]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          getAssignedIssuesUseCaseProvider.overrideWithValue(
            GetAssignedIssuesUseCase(issues),
          ),
          getTeamsUseCaseProvider.overrideWithValue(
            GetTeamsUseCase(_RecordingTeams()),
          ),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>.value(value: auth),
            BlocProvider<WorkspaceBloc>.value(value: workspace),
          ],
          child: const MaterialApp(home: MyTasksScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Acme task'), findsOneWidget);
    expect(find.text('Beta task'), findsNothing);
  });

  testWidgets('calls load teams only for the current organization', (
    tester,
  ) async {
    final teams = _RecordingTeams();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          getTeamsUseCaseProvider.overrideWithValue(GetTeamsUseCase(teams)),
          userAggregatedCallHistoryProvider.overrideWith(
            (ref, key) => Stream.value([]),
          ),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>.value(value: auth),
            BlocProvider<WorkspaceBloc>.value(value: workspace),
          ],
          child: const MaterialApp(home: CallsTabHost()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(teams.workspaceIds, ['Acme Workspace']);
    expect(teams.workspaceIds, isNot(contains('Beta Workspace')));
  });
}

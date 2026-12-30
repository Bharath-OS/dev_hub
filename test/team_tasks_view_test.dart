import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/github_app/data/model/github_app_installation_model.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/domain/repository/github_app_repository.dart';
import 'package:dev_hub/features/github_app/domain/usecases/github_app_usecases.dart';
import 'package:dev_hub/features/github_app/presentation/providers/github_app_providers.dart';
import 'package:dev_hub/features/membership/bloc/watch_members_bloc/watch_members_bloc.dart';
import 'package:dev_hub/features/task_management/data/models/issue_model.dart';
import 'package:dev_hub/features/task_management/domain/repository/issue_repository.dart';
import 'package:dev_hub/features/task_management/domain/usecases/issue_usecases.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:dev_hub/features/task_management/presentation/team_tasks_screen.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_kanban_board.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_list_tile.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_status_filter_chips.dart';
import 'package:dev_hub/features/task_management/providers/tasks_provider.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockMembersBloc extends Mock implements WatchMembersBloc {}

class _MockWorkspaceBloc extends Mock implements WorkspaceBloc {}

class _EmptyIssues implements IssueRepository {
  @override
  Future<Either<Failure, IssueModel>> createIssue(CreateIssueParams params) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, IssueModel>> updateIssue(UpdateIssueParams params) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, void>> deleteIssue(DeleteIssueParams params) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, IssueModel>> getIssue(GetIssueParams params) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, List<IssueModel>>> getAllIssues(
    GetAllIssuesParams params,
  ) async => right([
        IssueModel(
          issueId: 't1',
          title: 'Ship it',
          description: '',
          workspaceId: 'ws-1',
          teamId: '7',
          createdAt: '2026-01-01',
          updatedAt: '2026-01-01',
        ),
      ]);

  @override
  Future<Either<Failure, List<IssueModel>>> getAssignedIssues(
    GetAssignedIssuesParams params,
  ) => throw UnimplementedError();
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

void main() {
  testWidgets('team tasks shows filters only in List view and no GitHub rows', (
    tester,
  ) async {
    final auth = _MockAuthBloc();
    final members = _MockMembersBloc();
    final workspace = _MockWorkspaceBloc();
    when(() => auth.state).thenReturn(
      AuthSuccess(
        UserEntity(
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
        ),
      ),
    );
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());
    when(() => members.state).thenReturn(const MembersLoaded([]));
    when(() => members.stream).thenAnswer((_) => const Stream.empty());
    when(() => workspace.state).thenReturn(const WorkspaceLoaded([]));
    when(() => workspace.stream).thenAnswer((_) => const Stream.empty());
    registerFallbackValue(const WatchAllMembersEvent('ws-1'));
    when(() => members.add(any())).thenReturn(null);

    final team = TeamModel(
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

    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    final repo = _AppRepo();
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
            GetAllIssuesUseCase(_EmptyIssues()),
          ),
        ],
        child: MaterialApp(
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

    expect(find.text('List'), findsOneWidget);
    expect(find.text('Kanban'), findsOneWidget);
    expect(find.text('Linked repository'), findsNothing);
    expect(find.text('Pull requests'), findsNothing);
    expect(find.byType(TaskStatusFilterChips), findsOneWidget);
    expect(find.byType(TaskListTile), findsOneWidget);

    await tester.ensureVisible(find.textContaining('Completed ·'));
    await tester.pump();
    await tester.tap(find.textContaining('Completed ·'));
    await tester.pump();
    expect(find.byType(TaskListTile), findsNothing);

    await tester.tap(find.byKey(const Key('task-view-kanban')));
    await tester.pump();
    expect(find.byType(TaskStatusFilterChips), findsNothing);
    expect(find.byType(TaskKanbanBoard), findsOneWidget);
    expect(find.byKey(const Key('kanban-card-t1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('task-view-list')));
    await tester.pump();
    expect(find.byType(TaskStatusFilterChips), findsOneWidget);
    expect(find.byType(TaskListTile), findsNothing);
  });
}

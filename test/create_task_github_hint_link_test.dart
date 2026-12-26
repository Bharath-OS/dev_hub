import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/github_app/data/model/github_app_installation_model.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/domain/repository/github_app_repository.dart';
import 'package:dev_hub/features/github_app/domain/usecases/github_app_usecases.dart';
import 'package:dev_hub/features/github_app/presentation/providers/github_app_providers.dart';
import 'package:dev_hub/features/membership/bloc/watch_members_bloc/watch_members_bloc.dart';
import 'package:dev_hub/features/milestone/bloc/watch_milestones_bloc/watch_milestones_bloc.dart';
import 'package:dev_hub/features/task_management/presentation/create_task_bottom_sheet.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockMembersBloc extends Mock implements WatchMembersBloc {}

class _MockMilestonesBloc extends Mock implements WatchMilestonesBloc {}

class _DisconnectedRepo implements GitHubAppRepository {
  @override
  Stream<GitHubAppInstallationEntity> watchInstallation(String workspaceId) =>
      Stream.value(const GitHubAppInstallationModel());

  @override
  Future<Either<Failure, String>> prepareInstallUrl(String workspaceId) async =>
      right('');

  @override
  Future<Either<Failure, GitHubAppInstallationEntity>> refreshInstallation(
    String workspaceId,
  ) async =>
      right(const GitHubAppInstallationModel());

  @override
  Future<Either<Failure, int>> syncTeam({
    required String workspaceId,
    required String teamId,
  }) async =>
      right(0);
}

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

void main() {
  testWidgets(
    'create task GitHub issue option defaults off, is disabled without App, and hint opens GitHub App',
    (tester) async {
      final auth = _MockAuthBloc();
      final members = _MockMembersBloc();
      final milestones = _MockMilestonesBloc();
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
      when(() => milestones.state).thenReturn(
        const WatchMilestonesLoaded(milestones: [], workspaceId: 'ws-1'),
      );
      when(() => milestones.stream).thenAnswer((_) => const Stream.empty());
      registerFallbackValue(WatchAllMembersEvent('ws-1'));
      registerFallbackValue(WatchAllMilestonesEvent('ws-1'));
      when(() => members.add(any())).thenReturn(null);
      when(() => milestones.add(any())).thenReturn(null);

      final repo = _DisconnectedRepo();
      final router = GoRouter(
        initialLocation: '/create',
        routes: [
          GoRoute(
            path: '/create',
            builder: (context, _) => Scaffold(
              body: MultiBlocProvider(
                providers: [
                  BlocProvider<AuthBloc>.value(value: auth),
                  BlocProvider<WatchMembersBloc>.value(value: members),
                  BlocProvider<WatchMilestonesBloc>.value(value: milestones),
                ],
                child: CreateTaskBottomSheet(team: _team()),
              ),
            ),
          ),
          GoRoute(
            path: '/workspaces/:workspaceId/github-app',
            builder: (_, _) => const Scaffold(body: Text('github-app-screen')),
          ),
        ],
      );
      addTearDown(router.dispose);

      tester.view.physicalSize = const Size(390, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            watchGitHubAppInstallationUseCaseProvider.overrideWithValue(
              WatchGitHubAppInstallationUseCase(repo),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      final checkbox = tester.widget<CheckboxListTile>(
        find.byKey(const Key('create-github-issue-option')),
      );
      expect(checkbox.value, isFalse);
      expect(checkbox.onChanged, isNull);

      expect(find.text('Open GitHub App'), findsOneWidget);
      await tester.ensureVisible(find.text('Open GitHub App'));
      await tester.tap(find.text('Open GitHub App'));
      await tester.pumpAndSettle();
      expect(find.text('github-app-screen'), findsOneWidget);
    },
  );
}

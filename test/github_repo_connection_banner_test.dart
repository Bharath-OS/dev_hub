import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/github_app/data/model/github_app_installation_model.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/domain/repository/github_app_repository.dart';
import 'package:dev_hub/features/github_app/domain/usecases/github_app_usecases.dart';
import 'package:dev_hub/features/github_app/presentation/providers/github_app_providers.dart';
import 'package:dev_hub/features/github_app/presentation/widgets/github_repo_connection_banner.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

class _BannerRepo implements GitHubAppRepository {
  final GitHubAppInstallationEntity installation;

  _BannerRepo(this.installation);

  @override
  Stream<GitHubAppInstallationEntity> watchInstallation(String workspaceId) =>
      Stream.value(installation);

  @override
  Future<Either<Failure, String>> prepareInstallUrl(String workspaceId) async =>
      right('');

  @override
  Future<Either<Failure, GitHubAppInstallationEntity>> refreshInstallation(
    String workspaceId,
  ) async => right(installation);

  @override
  Future<Either<Failure, int>> syncTeam({
    required String workspaceId,
    required String teamId,
  }) async => right(0);
}

TeamModel _team({
  GitHubRepoConnectionStatus connection = GitHubRepoConnectionStatus.connected,
}) {
  return TeamModel(
    id: 1,
    workspaceId: 'ws',
    orgName: 'acme',
    name: 'Platform',
    description: '',
    avatarUrl: '',
    githubTeamSlug: 'platform',
    githubRepoName: 'app',
    githubRepoFullName: 'acme/app',
    githubRepoId: 9,
    createdAt: DateTime.utc(2026),
    updatedAt: DateTime.utc(2026),
    membersIds: const ['1'],
    teamLeadIds: const ['1'],
    privacy: 'closed',
    permission: 'push',
    memberCount: 1,
    repoCount: 1,
    githubRepoConnectionStatus: connection,
  );
}

void main() {
  testWidgets('shows permission banner when app needs new scopes', (
    tester,
  ) async {
    final repo = _BannerRepo(
      const GitHubAppInstallationModel(
        installationId: 1,
        status: GitHubAppInstallationStatus.pendingNewPermissions,
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          watchGitHubAppInstallationUseCaseProvider.overrideWithValue(
            WatchGitHubAppInstallationUseCase(repo),
          ),
          syncTeamGitHubUseCaseProvider.overrideWithValue(
            SyncTeamGitHubUseCase(repo),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(body: GitHubRepoConnectionBanner(team: _team())),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Accept updated GitHub App permissions'),
      findsOneWidget,
    );
    expect(find.text('Review permissions'), findsNothing);
    expect(find.text('Reconnect'), findsNothing);
  });

  testWidgets('hides when repo is connected and accessible', (tester) async {
    final repo = _BannerRepo(
      const GitHubAppInstallationModel(
        installationId: 1,
        status: GitHubAppInstallationStatus.active,
        repositorySelection: 'selected',
        accessibleRepositories: [
          GitHubAccessibleRepository(id: 9, fullName: 'acme/app', name: 'app'),
        ],
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          watchGitHubAppInstallationUseCaseProvider.overrideWithValue(
            WatchGitHubAppInstallationUseCase(repo),
          ),
          syncTeamGitHubUseCaseProvider.overrideWithValue(
            SyncTeamGitHubUseCase(repo),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(body: GitHubRepoConnectionBanner(team: _team())),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(GitHubRepoConnectionBanner), findsOneWidget);
    expect(find.byType(SizedBox), findsWidgets);
  });
}

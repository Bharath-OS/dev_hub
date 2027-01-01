import 'package:dev_hub/core/constants/theme.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/github_app/data/model/github_app_installation_model.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/domain/repository/github_app_repository.dart';
import 'package:dev_hub/features/github_app/domain/usecases/github_app_usecases.dart';
import 'package:dev_hub/features/github_app/presentation/providers/github_app_providers.dart';
import 'package:dev_hub/features/github_app/presentation/widgets/github_app_install_banner.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_quick_actions_grid.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:material_ui/material_ui.dart';

class _FakeRepo implements GitHubAppRepository {
  @override
  Stream<GitHubAppInstallationEntity> watchInstallation(String workspaceId) =>
      Stream.value(const GitHubAppInstallationModel());

  @override
  Future<Either<Failure, String>> prepareInstallUrl(String workspaceId) async =>
      right('https://example.com');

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

WorkspaceEntity _workspace() => WorkspaceEntity(
  id: 'ws1',
  name: 'Test Workspace',
  description: 'A workspace',
  avatarUrl: '',
  orgId: '1',
  repositoryName: 'acme/very-long-repository-name-that-might-overflow',
  githubOrgLogin: 'acme',
  adminId: '1',
);

void main() {
  testWidgets('Overview quick actions + GitHub status card fit at 390', (
    tester,
  ) async {
    final overflowErrors = <String>[];
    final old = FlutterError.onError;
    FlutterError.onError = (details) {
      final text = details.toString();
      if (text.contains('overflowed')) {
        overflowErrors.add(text);
      }
      old?.call(details);
    };
    addTearDown(() => FlutterError.onError = old);

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = _FakeRepo();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          watchGitHubAppInstallationUseCaseProvider.overrideWithValue(
            WatchGitHubAppInstallationUseCase(repo),
          ),
          prepareGitHubAppInstallUseCaseProvider.overrideWithValue(
            PrepareGitHubAppInstallUseCase(repo),
          ),
          refreshGitHubAppInstallationUseCaseProvider.overrideWithValue(
            RefreshGitHubAppInstallationUseCase(repo),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.appTheme,
          home: Scaffold(
            body: ListView(
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: GitHubAppInstallBanner(
                    workspaceId: 'ws1',
                    repositoryName:
                        'acme/very-long-repository-name-that-might-overflow',
                    canManage: true,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: WorkspaceQuickActionsGrid(
                    workspace: _workspace(),
                    onCreateTeam: () {},
                    onOpenTeams: () {},
                    onCreateTask: () {},
                    onOpenKanban: () {},
                    onMilestones: () {},
                    onSettings: () {},
                    onOpenMembers: () {},
                    onViewMilestones: () {},
                    onOpenRepository: () {},
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(overflowErrors, isEmpty);
    expect(tester.takeException(), isNull);
  });
}

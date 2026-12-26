import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/presentation/providers/github_app_providers.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_detail_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('workspace menu exposes labeled GitHub App entry and navigates', (
    tester,
  ) async {
    final workspace = WorkspaceEntity(
      id: 'ws-1',
      name: 'Acme',
      orgId: '1',
      githubOrgLogin: 'acme',
      repositoryName: 'acme/app',
      adminId: '1',
      memberUids: const ['1'],
      adminUids: const ['1'],
      numberOfTeams: 1,
    );

    final router = GoRouter(
      initialLocation: '/ws',
      routes: [
        GoRoute(
          path: '/ws',
          builder: (_, _) => Scaffold(
            appBar: WorkspaceDetailAppBar(
              workspace: workspace,
              canManageWorkspace: true,
            ),
            body: const Text('workspace-home'),
          ),
        ),
        GoRoute(
          path: '/workspaces/:workspaceId/github-app',
          builder: (_, _) => const Scaffold(body: Text('github-app-screen')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          githubAppInstallationProvider(workspace.id).overrideWith(
            (ref) => Stream.value(
              const GitHubAppInstallationEntity(
                installationId: 1,
                status: GitHubAppInstallationStatus.active,
                repositorySelection: 'all',
              ),
            ),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Workspace menu'));
    await tester.pumpAndSettle();

    expect(find.text('GitHub App'), findsOneWidget);
    expect(find.byIcon(Icons.hub_outlined), findsOneWidget);
    expect(
      AppRoutePaths.workspaceGitHubApp('ws-1'),
      '/workspaces/ws-1/github-app',
    );

    await tester.tap(find.text('GitHub App'));
    await tester.pumpAndSettle();
    expect(find.text('github-app-screen'), findsOneWidget);
  });
}

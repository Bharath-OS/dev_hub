import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/presentation/providers/github_app_providers.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_detail_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

WorkspaceEntity _workspace({String repo = 'codecrew306/dev_hub_test_repo'}) =>
    WorkspaceEntity(
      id: 'ws-1',
      name: 'Dev Hub',
      orgId: '1',
      githubOrgLogin: 'codecrew306',
      repositoryName: repo,
      adminId: '42',
      memberUids: const ['42'],
      adminUids: const ['42'],
      numberOfTeams: 1,
    );

const _connected = GitHubAppInstallationEntity(
  installationId: 99,
  accountLogin: 'codecrew306',
  status: GitHubAppInstallationStatus.active,
  repositorySelection: 'all',
);

const _notLinked = GitHubAppInstallationEntity(
  status: GitHubAppInstallationStatus.notConnected,
);

Widget _appBarHarness({
  required WorkspaceEntity workspace,
  required GitHubAppInstallationEntity installation,
  GoRouter? router,
}) {
  final child = Scaffold(
    appBar: WorkspaceDetailAppBar(
      workspace: workspace,
      canManageWorkspace: true,
    ),
    body: const Text('body'),
  );

  final app = router == null
      ? MaterialApp(home: child)
      : MaterialApp.router(routerConfig: router);

  return ProviderScope(
    overrides: [
      githubAppInstallationProvider(
        workspace.id,
      ).overrideWith((ref) => Stream.value(installation)),
    ],
    child: app,
  );
}

void main() {
  testWidgets('header shows repo name when GitHub App is connected', (
    tester,
  ) async {
    final workspace = _workspace();
    await tester.pumpWidget(
      _appBarHarness(workspace: workspace, installation: _connected),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('github.com/codecrew306/dev_hub_test_repo'),
      findsOneWidget,
    );
    expect(find.text('Not connected'), findsNothing);
    expect(find.byKey(const Key('workspace-repo-status')), findsOneWidget);
  });

  testWidgets(
    'header shows Not connected when GitHub App is not linked and opens settings',
    (tester) async {
      final workspace = _workspace();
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
            githubAppInstallationProvider(
              workspace.id,
            ).overrideWith((ref) => Stream.value(_notLinked)),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Not connected'), findsOneWidget);
      expect(
        find.text('github.com/codecrew306/dev_hub_test_repo'),
        findsNothing,
      );
      expect(
        find.byKey(const Key('workspace-repo-not-connected')),
        findsOneWidget,
      );
      expect(
        AppRoutePaths.workspaceGitHubApp('ws-1'),
        '/workspaces/ws-1/github-app',
      );

      await tester.tap(find.byKey(const Key('workspace-repo-not-connected')));
      await tester.pumpAndSettle();
      expect(find.text('github-app-screen'), findsOneWidget);
    },
  );

  testWidgets(
    'header shows Not connected when App is active but repo is inaccessible',
    (tester) async {
      const installation = GitHubAppInstallationEntity(
        installationId: 1,
        accountLogin: 'codecrew306',
        status: GitHubAppInstallationStatus.active,
        repositorySelection: 'selected',
        accessibleRepositories: [
          GitHubAccessibleRepository(
            id: 1,
            fullName: 'codecrew306/other_repo',
            name: 'other_repo',
          ),
        ],
      );

      await tester.pumpWidget(
        _appBarHarness(workspace: _workspace(), installation: installation),
      );
      await tester.pumpAndSettle();

      expect(find.text('Not connected'), findsOneWidget);
      expect(
        find.byKey(const Key('workspace-repo-not-connected')),
        findsOneWidget,
      );
    },
  );

  testWidgets('header Not connected chip fits at 390x844 without overflow', (
    tester,
  ) async {
    final errors = <FlutterErrorDetails>[];
    final oldHandler = FlutterError.onError;
    FlutterError.onError = (details) {
      errors.add(details);
      oldHandler?.call(details);
    };
    addTearDown(() => FlutterError.onError = oldHandler);

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _appBarHarness(
        workspace: _workspace(
          repo: 'codecrew306/dev_hub_test_repo_with_very_long_name',
        ),
        installation: _notLinked,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Not connected'), findsOneWidget);
    expect(
      errors.where((e) => e.toString().contains('overflowed')),
      isEmpty,
      reason: 'Repo status subtitle must not overflow at 390px',
    );
  });
}

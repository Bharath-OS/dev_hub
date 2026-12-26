import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/presentation/providers/github_app_providers.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_detail_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('hub header title ellipsizes at 390x844 without overflow', (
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
      ProviderScope(
        overrides: [
          githubAppInstallationProvider('ws-1').overrideWith(
            (ref) => Stream.value(
              const GitHubAppInstallationEntity(
                installationId: 1,
                status: GitHubAppInstallationStatus.active,
                repositorySelection: 'all',
              ),
            ),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            appBar: WorkspaceDetailAppBar(
              workspace: WorkspaceEntity(
                id: 'ws-1',
                name: 'DevHub Production Workspace Alpha',
                orgId: '1',
                githubOrgLogin: 'acme-org',
                repositoryName: 'acme-org/devhub-production-monorepo',
                adminId: '42',
              ),
              canManageWorkspace: true,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(
      errors.where((e) => e.toString().contains('overflowed')),
      isEmpty,
      reason: 'App bar must not overflow at 390px width',
    );
    expect(find.textContaining('DevHub'), findsWidgets);
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
    expect(find.byIcon(Icons.more_vert_rounded), findsOneWidget);

    final title = tester.widget<Text>(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('DevHub Production Workspace Alpha'),
      ),
    );
    expect(title.maxLines, 1);
    expect(title.overflow, TextOverflow.ellipsis);
  });
}

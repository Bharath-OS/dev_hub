import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_quick_actions_grid.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

WorkspaceEntity _workspace() => WorkspaceEntity(
      id: 'ws-qa',
      name: 'QA Hub',
      orgId: '1',
      githubOrgLogin: 'acme',
      repositoryName: 'acme/app',
      adminId: '42',
    );

void main() {
  testWidgets('quick actions open invite and create team in one tap', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WorkspaceQuickActionsGrid(workspace: _workspace()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Invite Member'), findsOneWidget);
    expect(find.text('Create Team'), findsOneWidget);

    await tester.tap(find.text('Invite Member'));
    await tester.pumpAndSettle();
    expect(find.text('Send Invite'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create Team'));
    await tester.pumpAndSettle();
    expect(find.text('Organize members and manage permissions.'), findsOneWidget);
  });
}
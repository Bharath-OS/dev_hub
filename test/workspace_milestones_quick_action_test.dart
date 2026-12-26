import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_quick_actions_grid.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

WorkspaceEntity _workspace() => WorkspaceEntity(
  id: 'ws',
  name: 'Acme',
  orgId: '1',
  githubOrgLogin: 'acme',
  repositoryName: 'dev-hub',
  adminId: 'a',
  memberUids: const ['a'],
  adminUids: const ['a'],
  numberOfTeams: 1,
);

void main() {
  testWidgets('Quick Actions exposes labeled Milestones entry', (tester) async {
    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: WorkspaceQuickActionsGrid(
              workspace: _workspace(),
              onMilestones: () => opened = true,
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('entry-quick-milestones')), findsOneWidget);
    expect(find.text('Milestones'), findsOneWidget);

    await tester.tap(find.byKey(const Key('entry-quick-milestones')));
    await tester.pump();
    expect(opened, isTrue);
  });
}

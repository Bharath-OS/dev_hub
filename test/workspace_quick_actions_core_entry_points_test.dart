import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_quick_actions_grid.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

WorkspaceEntity _workspace() => WorkspaceEntity(
  id: 'ws-1',
  name: 'Alpha Hub',
  orgId: '1',
  githubOrgLogin: 'acme',
  repositoryName: 'acme/app',
  adminId: '42',
);

void main() {
  testWidgets(
    'quick actions label teams, invite, members, create task, kanban, milestones, repository once',
    (tester) async {
      var openedTeams = false;
      var openedMilestones = false;
      var openedMembers = false;
      var openedRepo = false;
      var openedCreateTask = false;
      var openedKanban = false;

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: WorkspaceQuickActionsGrid(
                workspace: _workspace(),
                onCreateTeam: () => openedTeams = true,
                onOpenTeams: () => openedTeams = true,
                onCreateTask: () => openedCreateTask = true,
                onOpenKanban: () => openedKanban = true,
                onMilestones: () => openedMilestones = true,
                onOpenMembers: () => openedMembers = true,
                onOpenRepository: () => openedRepo = true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Teams'), findsOneWidget);
      expect(find.text('Invite'), findsOneWidget);
      expect(find.text('Members'), findsOneWidget);
      expect(find.text('Create Task'), findsOneWidget);
      expect(find.text('Kanban board'), findsOneWidget);
      expect(find.text('Milestones'), findsOneWidget);
      expect(find.text('Repository'), findsOneWidget);
      // Stakeholders live on overview via WorkspaceStakeholdersQuickEntry (#47).
      expect(find.text('Stakeholders'), findsNothing);
      expect(find.byKey(const Key('entry-quick-milestones')), findsOneWidget);
      expect(find.byKey(const Key('quick-action-kanban')), findsOneWidget);

      await tester.tap(find.text('Teams'));
      await tester.pump();
      expect(openedTeams, isTrue);

      await tester.tap(find.text('Members'));
      await tester.pump();
      expect(openedMembers, isTrue);

      await tester.tap(find.text('Create Task'));
      await tester.pump();
      expect(openedCreateTask, isTrue);

      await tester.tap(find.byKey(const Key('quick-action-kanban')));
      await tester.pump();
      expect(openedKanban, isTrue);

      await tester.tap(find.byKey(const Key('entry-quick-milestones')));
      await tester.pump();
      expect(openedMilestones, isTrue);

      await tester.tap(find.text('Repository'));
      await tester.pump();
      expect(openedRepo, isTrue);
    },
  );
}

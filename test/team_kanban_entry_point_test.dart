import 'package:dev_hub/core/platform/is_web_platform.dart';
import 'package:dev_hub/features/chat/chat/chat_app_bar.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

TeamModel _team() => TeamModel(
  id: 1,
  workspaceId: 'ws',
  orgName: 'acme',
  name: 'Platform',
  description: '',
  avatarUrl: '',
  githubTeamSlug: 'platform',
  githubRepoName: 'dev-hub',
  githubRepoFullName: 'acme/dev-hub',
  createdAt: DateTime.utc(2026, 1, 1),
  updatedAt: DateTime.utc(2026, 1, 1),
  membersIds: const ['1'],
  teamLeadIds: const ['1'],
  privacy: 'closed',
  permission: 'push',
  memberCount: 1,
  repoCount: 1,
);

void main() {
  testWidgets('team chat app bar exposes Kanban in overflow at 390px', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var openedKanban = false;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [isWebPlatformProvider.overrideWithValue(false)],
        child: MaterialApp(
          home: Scaffold(
            appBar: ChatAppBar(
              team: _team(),
              onTasksTap: () {},
              onKanbanTap: () => openedKanban = true,
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('entry-team-kanban')), findsNothing);

    await tester.tap(find.byTooltip('More team options'));
    await tester.pumpAndSettle();
    expect(find.text('Kanban board'), findsOneWidget);
    expect(find.byIcon(Icons.view_kanban_rounded), findsWidgets);

    await tester.tap(find.text('Kanban board'));
    await tester.pumpAndSettle();
    expect(openedKanban, isTrue);
  });
}

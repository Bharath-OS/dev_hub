import 'package:dev_hub/features/chat/chat/chat_app_bar.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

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
  testWidgets('team chat app bar exposes labeled Kanban entry at 390px', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var openedKanban = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: ChatAppBar(
            team: _team(),
            onTasksTap: () {},
            onKanbanTap: () => openedKanban = true,
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('entry-team-kanban')), findsOneWidget);
    expect(find.text('Kanban'), findsOneWidget);
    expect(find.byIcon(Icons.view_kanban_rounded), findsOneWidget);

    await tester.tap(find.byKey(const Key('entry-team-kanban')));
    await tester.pump();
    expect(openedKanban, isTrue);
  });
}

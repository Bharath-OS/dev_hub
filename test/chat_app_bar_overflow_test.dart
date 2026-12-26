import 'package:dev_hub/features/calls/presentation/widgets/team_call_entry_actions.dart';
import 'package:dev_hub/features/chat/chat/chat_app_bar.dart';
import 'package:dev_hub/features/notifications/presentation/widgets/notification_entry_actions.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

TeamModel _team() => TeamModel(
  id: 1,
  workspaceId: 'ws',
  orgName: 'acme',
  name: 'Platform Engineering',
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
  memberCount: 12,
  repoCount: 1,
);

void main() {
  testWidgets(
    'ChatAppBar with Tasks, Kanban, calls, and overflow fits at 390x844',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: ChatAppBar(
              team: _team(),
              onCallTap: () {},
              onVideoTap: () {},
              onTasksTap: () {},
              onKanbanTap: () {},
              onToggleChatMute: () {},
              onCallHistoryTap: () {},
              onSearchTap: () {},
              onInfoTap: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(ChatAppBar), findsOneWidget);
      expect(find.byKey(const Key('entry-team-tasks')), findsOneWidget);
      expect(find.byKey(const Key('entry-team-kanban')), findsOneWidget);
      expect(find.byKey(TeamCallEntryActions.voiceKey), findsOneWidget);
      expect(find.byKey(TeamCallEntryActions.videoKey), findsOneWidget);
      // Mute stays a labeled overflow entry (not a third toolbar IconButton).
      expect(find.byKey(TeamNotificationsEntryButton.entryKey), findsNothing);

      await tester.tap(find.byTooltip('More team options'));
      await tester.pumpAndSettle();
      expect(
        find.text(TeamNotificationsEntryButton.muteTooltip),
        findsOneWidget,
      );
    },
  );
}

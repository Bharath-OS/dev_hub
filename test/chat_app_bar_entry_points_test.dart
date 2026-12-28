import 'package:dev_hub/core/platform/is_web_platform.dart';
import 'package:dev_hub/features/calls/presentation/widgets/team_call_entry_actions.dart';
import 'package:dev_hub/features/chat/chat/chat_app_bar.dart';
import 'package:dev_hub/features/notifications/presentation/widgets/notification_entry_actions.dart';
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
  testWidgets('ChatAppBar exposes labeled call entries and mute in overflow', (
    tester,
  ) async {
    var voice = 0;
    var video = 0;
    var mute = 0;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [isWebPlatformProvider.overrideWithValue(false)],
        child: MaterialApp(
          home: Scaffold(
            appBar: ChatAppBar(
              team: _team(),
              onCallTap: () => voice++,
              onVideoTap: () => video++,
              onToggleChatMute: () => mute++,
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(TeamCallEntryActions.voiceKey), findsOneWidget);
    expect(find.byKey(TeamCallEntryActions.videoKey), findsOneWidget);
    expect(find.byTooltip(TeamCallEntryActions.voiceTooltip), findsOneWidget);
    expect(find.byTooltip(TeamCallEntryActions.videoTooltip), findsOneWidget);
    expect(find.byKey(TeamNotificationsEntryButton.entryKey), findsNothing);

    await tester.tap(find.byKey(TeamCallEntryActions.voiceKey));
    await tester.tap(find.byKey(TeamCallEntryActions.videoKey));
    await tester.pump();
    expect(voice, 1);
    expect(video, 1);

    await tester.tap(find.byTooltip('More team options'));
    await tester.pumpAndSettle();
    expect(find.text(TeamNotificationsEntryButton.muteTooltip), findsOneWidget);
    await tester.tap(find.text(TeamNotificationsEntryButton.muteTooltip));
    await tester.pumpAndSettle();
    expect(mute, 1);
  });
}

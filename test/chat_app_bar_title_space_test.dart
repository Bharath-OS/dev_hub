import 'package:dev_hub/core/constants/theme.dart';
import 'package:dev_hub/features/calls/presentation/widgets/team_call_entry_actions.dart';
import 'package:dev_hub/features/chat/chat/chat_app_bar.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:flutter/rendering.dart';
import 'package:dev_hub/core/platform/is_web_platform.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

TeamModel _team(String name) => TeamModel(
  id: 1,
  workspaceId: 'ws',
  orgName: 'acme',
  name: name,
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
  for (final dark in [false, true]) {
    testWidgets(
      'long team title keeps ~12 visible chars at 390 (${dark ? 'dark' : 'light'})',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        const name = 'Platform Engineering Squad Alpha';
        await tester.pumpWidget(
          ProviderScope(
            overrides: [isWebPlatformProvider.overrideWithValue(false)],
            child: MaterialApp(
              theme: dark ? AppTheme.darkTheme : AppTheme.appTheme,
              home: Scaffold(
                appBar: ChatAppBar(
                  team: _team(name),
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
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        // Inline Tasks/Kanban hide at narrow width.
        expect(find.byKey(const Key('entry-team-tasks')), findsNothing);
        expect(find.byKey(const Key('entry-team-kanban')), findsNothing);
        expect(find.byKey(TeamCallEntryActions.voiceKey), findsOneWidget);

        final title = tester.widget<Text>(
          find.byKey(const Key('chat-app-bar-title')),
        );
        expect(title.data, name);
        final render = tester.renderObject<RenderParagraph>(
          find.byKey(const Key('chat-app-bar-title')),
        );
        expect(render.size.width, greaterThanOrEqualTo(96));
      },
    );
  }
}

import 'package:dev_hub/core/platform/is_web_platform.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/calls/presentation/widgets/team_call_entry_actions.dart';
import 'package:dev_hub/features/notifications/presentation/widgets/notification_entry_actions.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_nav_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child) => ProviderScope(
  overrides: [isWebPlatformProvider.overrideWithValue(false)],
  child: child,
);

void main() {
  group('Team call entry points', () {
    testWidgets('voice and video entries expose labels and invoke start', (
      tester,
    ) async {
      var voiceTaps = 0;
      var videoTaps = 0;

      await tester.pumpWidget(
        _wrap(
          MaterialApp(
            home: Scaffold(
              body: TeamCallEntryActions(
                onVoiceCall: () => voiceTaps++,
                onVideoCall: () => videoTaps++,
              ),
            ),
          ),
        ),
      );

      expect(find.byKey(TeamCallEntryActions.voiceKey), findsOneWidget);
      expect(find.byKey(TeamCallEntryActions.videoKey), findsOneWidget);
      expect(find.byTooltip(TeamCallEntryActions.voiceTooltip), findsOneWidget);
      expect(find.byTooltip(TeamCallEntryActions.videoTooltip), findsOneWidget);

      await tester.tap(find.byKey(TeamCallEntryActions.voiceKey));
      await tester.tap(find.byKey(TeamCallEntryActions.videoKey));
      await tester.pump();

      expect(voiceTaps, 1);
      expect(videoTaps, 1);
    });

    testWidgets('disabled call entries stay visible with tooltips', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const MaterialApp(
            home: Scaffold(
              body: TeamCallEntryActions(onVoiceCall: null, onVideoCall: null),
            ),
          ),
        ),
      );

      expect(find.byKey(TeamCallEntryActions.voiceKey), findsOneWidget);
      expect(find.byKey(TeamCallEntryActions.videoKey), findsOneWidget);
      expect(find.byTooltip(TeamCallEntryActions.voiceTooltip), findsOneWidget);
      expect(find.byTooltip(TeamCallEntryActions.videoTooltip), findsOneWidget);
    });

    testWidgets('Calls tab host entry navigates via main shell nav label', (
      tester,
    ) async {
      var tappedIndex = -1;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: const Text('body'),
            bottomNavigationBar: CustomNavBar(
              currentIndex: 0,
              onTap: (i) => tappedIndex = i,
            ),
          ),
        ),
      );

      expect(find.text('Calls'), findsOneWidget);
      expect(find.byIcon(Icons.call_outlined), findsOneWidget);

      await tester.tap(find.text('Calls'));
      await tester.pump();
      expect(tappedIndex, 2);
    });
  });

  group('Notification entry points', () {
    testWidgets('team notifications entry exposes tooltip and toggles mute', (
      tester,
    ) async {
      var toggles = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TeamNotificationsEntryButton(
              muted: false,
              onToggleMute: () => toggles++,
            ),
          ),
        ),
      );

      expect(find.byKey(TeamNotificationsEntryButton.entryKey), findsOneWidget);
      expect(
        find.byTooltip(TeamNotificationsEntryButton.muteTooltip),
        findsOneWidget,
      );

      await tester.tap(find.byKey(TeamNotificationsEntryButton.entryKey));
      await tester.pump();
      expect(toggles, 1);
    });

    testWidgets('muted team notifications entry shows unmute tooltip', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: TeamNotificationsEntryButton(muted: true, onToggleMute: null),
          ),
        ),
      );

      expect(
        find.byTooltip(TeamNotificationsEntryButton.unmuteTooltip),
        findsOneWidget,
      );
    });

    testWidgets('main shell notifications entry opens preferences sheet', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppBar(
              actions: [
                MainShellNotificationsEntryButton(
                  pushEnabled: true,
                  onOpenPreferences: () {
                    showModalBottomSheet<void>(
                      context: tester.element(
                        find.byKey(MainShellNotificationsEntryButton.entryKey),
                      ),
                      builder: (_) => const Text('Notification preferences'),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      );

      expect(
        find.byKey(MainShellNotificationsEntryButton.entryKey),
        findsOneWidget,
      );
      expect(
        find.byTooltip(MainShellNotificationsEntryButton.tooltip),
        findsOneWidget,
      );

      await tester.tap(find.byKey(MainShellNotificationsEntryButton.entryKey));
      await tester.pumpAndSettle();

      expect(find.text('Notification preferences'), findsOneWidget);
    });

    testWidgets('main shell notifications entry can navigate via callback', (
      tester,
    ) async {
      final router = GoRouter(
        initialLocation: AppRoutePaths.homeWorkspaces,
        routes: [
          GoRoute(
            path: AppRoutePaths.homeWorkspaces,
            builder: (context, _) => Scaffold(
              appBar: AppBar(
                actions: [
                  MainShellNotificationsEntryButton(
                    pushEnabled: true,
                    onOpenPreferences: () =>
                        context.go(AppRoutePaths.homeProfile),
                  ),
                ],
              ),
              body: const Text('workspaces'),
            ),
          ),
          GoRoute(
            path: AppRoutePaths.homeProfile,
            builder: (_, _) => const Scaffold(body: Text('profile-tab')),
          ),
        ],
      );

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.tap(find.byKey(MainShellNotificationsEntryButton.entryKey));
      await tester.pumpAndSettle();
      expect(find.text('profile-tab'), findsOneWidget);
    });
  });
}

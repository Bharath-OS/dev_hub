import 'package:dev_hub/core/platform/is_web_platform.dart';
import 'package:dev_hub/features/calls/presentation/widgets/team_call_entry_actions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('mobile path: call buttons remain tappable', (tester) async {
    var voice = 0;
    var video = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [isWebPlatformProvider.overrideWithValue(false)],
        child: MaterialApp(
          home: Scaffold(
            body: TeamCallEntryActions(
              onVoiceCall: () => voice++,
              onVideoCall: () => video++,
            ),
          ),
        ),
      ),
    );
    expect(find.byKey(TeamCallEntryActions.voiceKey), findsOneWidget);
    expect(
      TeamCallEntryActions.webUnavailableTooltip,
      'Calls are available in the mobile app',
    );
    await tester.tap(find.byKey(TeamCallEntryActions.voiceKey));
    await tester.tap(find.byKey(TeamCallEntryActions.videoKey));
    expect(voice, 1);
    expect(video, 1);
  });

  testWidgets('web path: call buttons disabled with mobile-only tooltip', (
    tester,
  ) async {
    var voice = 0;
    var video = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [isWebPlatformProvider.overrideWithValue(true)],
        child: MaterialApp(
          home: Scaffold(
            body: TeamCallEntryActions(
              onVoiceCall: () => voice++,
              onVideoCall: () => video++,
            ),
          ),
        ),
      ),
    );

    final voiceButton = tester.widget<IconButton>(
      find.byKey(TeamCallEntryActions.voiceKey),
    );
    final videoButton = tester.widget<IconButton>(
      find.byKey(TeamCallEntryActions.videoKey),
    );
    expect(voiceButton.onPressed, isNull);
    expect(videoButton.onPressed, isNull);
    expect(
      find.byTooltip(TeamCallEntryActions.webUnavailableTooltip),
      findsNWidgets(2),
    );

    await tester.tap(find.byKey(TeamCallEntryActions.voiceKey));
    await tester.tap(find.byKey(TeamCallEntryActions.videoKey));
    expect(voice, 0);
    expect(video, 0);
  });
}

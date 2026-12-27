import 'package:dev_hub/features/calls/presentation/widgets/team_call_entry_actions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('call entry actions expose web mobile-only tooltip constant', (
    tester,
  ) async {
    var voice = 0;
    var video = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TeamCallEntryActions(
            onVoiceCall: () => voice++,
            onVideoCall: () => video++,
          ),
        ),
      ),
    );
    expect(find.byKey(TeamCallEntryActions.voiceKey), findsOneWidget);
    expect(find.byKey(TeamCallEntryActions.videoKey), findsOneWidget);
    expect(
      TeamCallEntryActions.webUnavailableTooltip,
      'Calls are available in the mobile app',
    );

    // On VM tests kIsWeb is false — buttons remain tappable (mobile path).
    if (!kIsWeb) {
      await tester.tap(find.byKey(TeamCallEntryActions.voiceKey));
      await tester.tap(find.byKey(TeamCallEntryActions.videoKey));
      expect(voice, 1);
      expect(video, 1);
    }
  });
}

import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/calls/presentation/screens/calls_tab_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CallsTabScreen empty state when no history', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userAggregatedCallHistoryProvider.overrideWith(
            (ref, key) => Stream.value([]),
          ),
        ],
        child: const MaterialApp(
          home: CallsTabScreen(
            participantUid: 'uid-1',
            teamHistoryKeys: [
              TeamCallHistoryKey(
                workspaceId: 'ws',
                teamId: '1',
                participantUid: 'uid-1',
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('No calls yet'),
      findsOneWidget,
    );
  });

  testWidgets('CallsTabScreen lists calls from provider', (tester) async {
    final calls = [
      TeamCallEntity(
        id: 'c1',
        workspaceId: 'ws',
        teamId: '1',
        channelName: 'ch',
        callerUid: 'uid-a',
        callerName: 'Taylor',
        calleeUid: 'uid-1',
        calleeName: 'Me',
        mediaType: CallMediaType.voice,
        status: TeamCallStatus.ended,
        createdAt: DateTime.utc(2026, 5, 1),
        durationSeconds: 30,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userAggregatedCallHistoryProvider.overrideWith(
            (ref, key) => Stream.value(calls),
          ),
        ],
        child: const MaterialApp(
          home: CallsTabScreen(
            participantUid: 'uid-1',
            teamHistoryKeys: [
              TeamCallHistoryKey(
                workspaceId: 'ws',
                teamId: '1',
                participantUid: 'uid-1',
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Taylor'), findsOneWidget);
  });
}
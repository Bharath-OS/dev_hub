import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/presentation/widgets/call_history_list_tile.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

void main() {
  testWidgets('shows caller, participants, answered and duration', (tester) async {
    final call = TeamCallEntity(
      id: '1',
      workspaceId: 'ws',
      teamId: '9',
      channelName: 'ch',
      callerUid: 'uid-a',
      callerName: 'Alice',
      calleeUid: 'uid-b',
      calleeName: 'Bob',
      mediaType: CallMediaType.voice,
      status: TeamCallStatus.ended,
      createdAt: DateTime.utc(2026, 6, 15, 10, 0),
      durationSeconds: 125,
      answeredAt: DateTime.utc(2026, 6, 15, 10, 1),
    );
    final format = DateFormat.MMMd().add_jm();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CallHistoryListTile(
            call: call,
            selfUid: 'uid-b',
            timeFormat: format,
            teamLabel: 'Platform',
          ),
        ),
      ),
    );

    expect(find.text('Alice'), findsOneWidget);
    expect(find.textContaining('Bob'), findsWidgets);
    expect(find.textContaining('Answered'), findsOneWidget);
    expect(find.textContaining('2m 5s'), findsOneWidget);
    expect(find.text('Platform'), findsOneWidget);
  });

  testWidgets('shows missed state', (tester) async {
    final call = TeamCallEntity(
      id: '2',
      workspaceId: 'ws',
      teamId: '9',
      channelName: 'ch',
      callerUid: 'uid-a',
      callerName: 'Alice',
      calleeUid: 'uid-b',
      calleeName: 'Bob',
      mediaType: CallMediaType.voice,
      status: TeamCallStatus.missed,
      createdAt: DateTime.utc(2026, 6, 15, 10, 0),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CallHistoryListTile(
            call: call,
            selfUid: 'uid-b',
            timeFormat: DateFormat.MMMd().add_jm(),
          ),
        ),
      ),
    );

    expect(find.textContaining('Missed'), findsOneWidget);
  });
}
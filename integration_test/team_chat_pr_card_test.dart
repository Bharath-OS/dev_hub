import 'package:dev_hub/features/chat/domain/entity/message_entity.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/team_chat_messages_view.dart';
import 'helpers/test_fixtures.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('team chat message list renders PR activity as a task card', (
    tester,
  ) async {
    final messages = [
      MessageEntity(
        id: 'm-text',
        workspaceId: IntegrationFixtures.workspaceId,
        teamId: '42',
        senderId: 'u1',
        senderName: 'Alex',
        type: 'text',
        text: 'Ship it!',
        createdAt: DateTime.utc(2026, 6, 1, 9, 0),
        status: 'sent',
      ),
      MessageEntity(
        id: 'm-pr',
        workspaceId: IntegrationFixtures.workspaceId,
        teamId: '42',
        senderId: 'github',
        senderName: 'GitHub',
        type: 'pullRequest',
        text: '',
        createdAt: DateTime.utc(2026, 6, 1, 9, 31),
        status: 'sent',
        prEvent: 'prMerged',
        prTitle: 'feat: notifications',
        prNumber: 12,
        prUrl: 'https://example.com/pr/12',
        taskId: '7',
        taskTitle: 'Alerts',
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TeamChatMessagesView(messages: messages),
        ),
      ),
    );

    expect(find.text('Ship it!'), findsOneWidget);
    expect(find.text('Task completed'), findsOneWidget);
    expect(
      find.text(
        'The task Alerts was completed when the pull request was merged.',
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(find.text('View PR #12'), findsOneWidget);
  });
}
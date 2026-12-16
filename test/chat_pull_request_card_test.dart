import 'package:dev_hub/features/chat/chat/chat_pull_request_card.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows merged styling for prMerged event', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatPullRequestCard(
            message: const ChatMessage(
              id: 'm1',
              senderName: 'GitHub',
              time: '9:31 AM',
              isOutgoing: false,
              type: ChatMessageType.pullRequest,
              prTitle: 'feat: auth',
              prTask: 'Task #42 — Login',
              prUrl: 'https://example.com/pr/1',
              prEvent: 'prMerged',
              prNumber: 1,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Pull request merged'), findsOneWidget);
    expect(find.text('GitHub'), findsOneWidget);
  });

  testWidgets('opens GitHub callback when View on GitHub tapped', (tester) async {
    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatPullRequestCard(
            message: const ChatMessage(
              id: 'm2',
              senderName: 'GitHub',
              time: '9:31 AM',
              isOutgoing: false,
              type: ChatMessageType.pullRequest,
              prTitle: 'fix: bug',
              prUrl: 'https://example.com/pr/2',
              prEvent: 'prOpened',
            ),
            onViewGitHub: () => opened = true,
          ),
        ),
      ),
    );

    await tester.tap(find.text('GitHub'));
    await tester.pump();
    expect(opened, isTrue);
  });
}
import 'package:dev_hub/features/chat/domain/entity/message_entity.dart';
import 'package:dev_hub/features/chat/presentation/widgets/chat_message_list.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shows date chip between messages on different days', (
    tester,
  ) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);

    final messages = [
      MessageEntity(
        id: '1',
        workspaceId: 'w',
        teamId: 't',
        senderId: 'other',
        senderName: 'Alex',
        type: 'text',
        text: 'Yesterday hello',
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
        status: 'sent',
      ),
      MessageEntity(
        id: '2',
        workspaceId: 'w',
        teamId: 't',
        senderId: 'other',
        senderName: 'Alex',
        type: 'text',
        text: 'Today hello',
        createdAt: DateTime.now(),
        status: 'sent',
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatMessageList(
            messages: messages,
            currentUserId: 'me',
            scrollController: scroll,
          ),
        ),
      ),
    );

    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Today hello'), findsOneWidget);
  });
}
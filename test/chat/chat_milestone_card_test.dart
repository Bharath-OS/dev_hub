import 'package:dev_hub/features/chat/data/models/message_model.dart';
import 'package:dev_hub/features/chat/presentation/widgets/chat_message_list.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('milestone completion card shows the shared celebration copy', (
    tester,
  ) async {
    var opened = false;
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    final message = MessageModel.fromFirestore(
      id: 'm1',
      data: {
        'senderId': 'u1',
        'senderName': 'Ada',
        'type': 'milestoneCompleted',
        'text':
            'Ada closed “Launch week” for the workspace. Time to celebrate that win!',
        'milestoneHeadline': 'Milestone reached 🏆',
        'milestoneId': 'ms-1',
        'milestoneTitle': 'Launch week',
        'createdAt': DateTime(2027, 1, 1, 12),
      },
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatMessageList(
            messages: [message],
            currentUserId: 'u2',
            scrollController: scroll,
            onOpenMilestone: () => opened = true,
          ),
        ),
      ),
    );

    expect(find.text('Milestone reached 🏆'), findsOneWidget);
    expect(
      find.text(
        'Ada closed “Launch week” for the workspace. Time to celebrate that win!',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Milestone reached 🏆'));
    expect(opened, isTrue);
  });
}

import 'package:dev_hub/features/chat/chat/chat_text_message_bubble.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/chat/presentation/utils/chat_bubble_layout.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('caps bubble width on wide layout', (tester) async {
  const wide = Size(1280, 800);
    tester.view.physicalSize = wide;
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: ChatTextMessageBubble(
              message: const ChatMessage(
                id: '1',
                senderName: 'You',
                time: '9:00 AM',
                isOutgoing: true,
                type: ChatMessageType.text,
                text:
                    'Long outgoing message that should wrap inside a capped width container on desktop.',
              ),
            ),
          ),
        ),
      ),
    );

    final maxExpected = ChatBubbleLayout.maxContentWidth(
      tester.element(find.byType(ChatTextMessageBubble)),
    );
    final box = tester.renderObject<RenderBox>(
      find.ancestor(
        of: find.textContaining('Long outgoing'),
        matching: find.byType(ConstrainedBox),
      ).first,
    );
    expect(box.constraints.maxWidth, maxExpected);
    expect(maxExpected, 480);
  });

  testWidgets('does not overflow at 360px width', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ChatTextMessageBubble(
              message: const ChatMessage(
                id: '1',
                senderName: 'Alex',
                time: '9:00 AM',
                isOutgoing: false,
                type: ChatMessageType.text,
                text:
                    'Incoming message on a narrow phone with enough words to force wrap.',
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
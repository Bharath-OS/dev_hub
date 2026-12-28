import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/chat/chat/chat_input_bar.dart';
import 'package:dev_hub/features/chat/chat/chat_text_message_bubble.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('compact chat text tokens exist at expected sizes', () {
    expect(AppTextStyles.bodyCompact.fontSize, 14);
    expect(AppTextStyles.bodyCompactMedium.fontSize, 14);
    expect(AppTextStyles.captionSmall.fontSize, 11);
    expect(AppTextStyles.caption.fontSize, 13);
  });

  testWidgets('compose field and bubbles use token styles without raw fontSize', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              ChatInputBar(teamName: 'Platform', onSendMessage: (_) {}),
              const ChatTextMessageBubble(
                message: ChatMessage(
                  id: '1',
                  senderName: 'You',
                  time: '9:00 AM',
                  isOutgoing: true,
                  type: ChatMessageType.text,
                  text: 'Hello token world',
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.style?.fontSize, AppTextStyles.bodyCompact.fontSize);
    expect(field.decoration?.hintStyle?.fontSize, AppTextStyles.bodyCompact.fontSize);

    final bubbleText = tester.widget<Text>(find.text('Hello token world'));
    expect(bubbleText.style?.fontSize, AppTextStyles.bodyCompact.fontSize);

    final sendIcon = tester.widget<Icon>(find.byIcon(Icons.mic_rounded));
    final iconContext = tester.element(find.byIcon(Icons.mic_rounded));
    expect(sendIcon.color, AppColors.onPrimaryFillOf(iconContext));
  });
}

import 'package:dev_hub/features/chat/presentation/utils/chat_bubble_layout.dart';
import 'package:dev_hub/features/chat/presentation/utils/chat_text_wrapping.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('breakLongChatTokens inserts wrap points in long URLs', () {
    const url =
        'https://github.com/Bharath-OS/dev_hub/pull/65/files?w=1&diff=split';
    final broken = breakLongChatTokens(url);
    expect(broken.contains('\u200B'), isTrue);
    expect(broken.replaceAll('\u200B', ''), url);
  });

  test('breakLongChatTokens preserves spaces in normal sentences', () {
    expect(breakLongChatTokens('Today hello'), 'Today hello');
    expect(breakLongChatTokens('Hello token world'), 'Hello token world');
  });

  test('breakLongChatTokens does not split emoji grapheme clusters', () {
    final emojiToken = '😀' * 60;
    final broken = breakLongChatTokens(emojiToken, chunkSize: 24);
    expect(broken.replaceAll('\u200B', ''), emojiToken);
    // Every chunk boundary is between full emoji, never a lone surrogate.
    for (final part in broken.split('\u200B')) {
      expect(part.runes.length, part.characters.length);
    }
  });

  testWidgets('phone bubble max width is about 75% of viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    late double maxW;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            maxW = ChatBubbleLayout.maxContentWidth(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(maxW, closeTo(390 * 0.75, 8));
  });
}

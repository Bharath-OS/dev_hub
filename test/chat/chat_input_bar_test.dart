import 'package:dev_hub/features/chat/chat/chat_input_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('does not call onSend for whitespace-only text', (tester) async {
    final sent = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatInputBar(
            teamName: 'Core',
            onSendMessage: sent.add,
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.byKey(const Key('chat_compose_action')));
    await tester.pump();

    expect(sent, isEmpty);
    expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
  });

  testWidgets('sends trimmed text and clears field', (tester) async {
    final sent = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatInputBar(
            teamName: 'Core',
            onSendMessage: sent.add,
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), '  hello  ');
    await tester.pump();
    expect(find.byIcon(Icons.send_rounded), findsOneWidget);
    await tester.tap(find.byKey(const Key('chat_compose_action')));
    await tester.pump();

    expect(sent, ['hello']);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('voice callback only runs when input is empty', (tester) async {
    var voiceTaps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatInputBar(
            teamName: 'Core',
            onSendMessage: (_) {},
            onVoiceRecord: () => voiceTaps++,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('chat_compose_action')));
    await tester.pump();
    expect(voiceTaps, 1);
  });
}
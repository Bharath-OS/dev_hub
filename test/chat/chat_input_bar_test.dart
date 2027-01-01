import 'package:dev_hub/features/chat/chat/chat_input_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('does not call onSend for whitespace-only text', (tester) async {
    final sent = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatInputBar(teamName: 'Core', onSendMessage: sent.add),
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
          body: ChatInputBar(teamName: 'Core', onSendMessage: sent.add),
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

  testWidgets('typing @ lists and inserts a team username', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatInputBar(
            teamName: 'Core',
            mentionUsernames: const ['ada', 'sam'],
            onSendMessage: (_) {},
          ),
        ),
      ),
    );

    await tester.enterText(find.byKey(const Key('chat_compose_field')), '@a');
    await tester.pump();
    expect(find.byKey(const Key('chat_mention_suggestions')), findsOneWidget);
    expect(find.text('@ada'), findsOneWidget);
    expect(find.text('@sam'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('chat_compose_field')), '@ad');
    await tester.pump();
    expect(find.text('@ada'), findsOneWidget);
    expect(find.text('@sam'), findsNothing);

    await tester.tap(find.byKey(const Key('chat_mention_option_ada')));
    await tester.pump();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('chat_compose_field')))
          .controller!
          .text,
      '@ada ',
    );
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

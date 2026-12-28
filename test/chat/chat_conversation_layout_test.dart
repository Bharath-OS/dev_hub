import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/chat/chat/chat_input_bar.dart';
import 'package:dev_hub/features/chat/chat/chat_task_created_card.dart';
import 'package:dev_hub/features/chat/chat/chat_text_message_bubble.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/chat/domain/entity/message_entity.dart';
import 'package:dev_hub/features/chat/domain/usecases/send_media_message_usecase.dart';
import 'package:dev_hub/features/chat/domain/usecases/send_text_message_usecase.dart';
import 'package:dev_hub/features/chat/domain/usecases/watch_messages_usecase.dart';
import 'package:dev_hub/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:dev_hub/features/chat/presentation/widgets/chat_conversation_shell.dart';
import 'package:dev_hub/features/chat/presentation/widgets/chat_message_list.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_chat_repository.dart';

const _phone = Size(390, 844);

MessageEntity _text({
  required String id,
  required String text,
  String senderId = 'u1',
  String senderName = 'Alex',
}) {
  return MessageEntity(
    id: id,
    workspaceId: 'ws',
    teamId: '42',
    senderId: senderId,
    senderName: senderName,
    type: 'text',
    text: text,
    createdAt: DateTime.utc(2026, 3, 1, 12),
    status: 'sent',
  );
}

void main() {
  late FakeChatRepository repository;
  late ChatBloc bloc;

  setUp(() {
    repository = FakeChatRepository();
    bloc = ChatBloc(
      watchMessagesUseCase: WatchMessagesUseCase(repository),
      sendTextMessageUseCase: SendTextMessageUseCase(repository),
      sendMediaMessageUseCase: SendMediaMessageUseCase(repository),
    );
  });

  tearDown(() async {
    repository.dispose();
    await bloc.close();
  });

  void setPhoneSurface(WidgetTester tester) {
    tester.view.physicalSize = _phone;
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Future<void> pumpShell(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          resizeToAvoidBottomInset: true,
          body: BlocProvider<ChatBloc>.value(
            value: bloc,
            child: const ChatConversationShell(
              teamName: 'Platform',
              workspaceId: 'ws',
              teamId: '42',
              senderId: 'local-user',
              senderName: 'Dev',
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 80));
    });
    await tester.pump();
  }

  testWidgets('long system task-created message wraps without overflow at 390x844', (
    tester,
  ) async {
    setPhoneSurface(tester);
    final longTitle =
        'Implement end-to-end team chat media sharing with very long descriptive title that must wrap on a phone';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 390,
            height: 844,
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      ChatTaskCreatedCard(
                        message: ChatMessage(
                          id: 't1',
                          senderName: 'Sam Engineer',
                          time: '12:05 PM',
                          isOutgoing: false,
                          type: ChatMessageType.taskCreated,
                          taskTitle: longTitle,
                          assigneeLogins: const [
                            'alice-with-a-long-handle',
                            'bob-with-another-long-handle',
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SafeArea(
                  top: false,
                  child: ChatInputBar(
                    teamName: 'Platform',
                    onSendMessage: _noopSend,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Task created'), findsOneWidget);
    expect(find.byType(ChatInputBar), findsOneWidget);
    expect(find.byKey(const Key('chat_attach_button')), findsOneWidget);
  });

  testWidgets('long user messages wrap without overflow and keep composer at 390x844', (
    tester,
  ) async {
    setPhoneSurface(tester);
    const longOutgoing =
        'Outgoing chat text that is intentionally very long so it must wrap across multiple lines on a narrow phone viewport without clipping past the bubble edge.';
    const longIncoming =
        'Incoming reply that is also intentionally lengthy to verify incoming bubbles wrap cleanly beside the avatar without horizontal overflow on mobile web.';

    final scrollController = ScrollController();
    addTearDown(scrollController.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          resizeToAvoidBottomInset: true,
          body: SizedBox(
            width: 390,
            height: 844,
            child: Column(
              children: [
                Expanded(
                  child: ChatMessageList(
                    messages: [
                      _text(
                        id: '1',
                        text: longIncoming,
                        senderId: 'u2',
                        senderName: 'Alex',
                      ),
                      _text(
                        id: '2',
                        text: longOutgoing,
                        senderId: 'local-user',
                      ),
                    ],
                    currentUserId: 'local-user',
                    scrollController: scrollController,
                  ),
                ),
                const SafeArea(
                  top: false,
                  child: ChatInputBar(
                    teamName: 'Platform',
                    onSendMessage: _noopSend,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(ChatTextMessageBubble), findsNWidgets(2));
    expect(find.byType(ChatInputBar), findsOneWidget);
    expect(find.byKey(const Key('chat_compose_field')), findsOneWidget);

    final composer = tester.getRect(find.byType(ChatInputBar));
    expect(composer.bottom, lessThanOrEqualTo(844.1));
    expect(composer.top, greaterThan(400));
  });

  testWidgets('empty chat keeps composer visible at 390x844', (tester) async {
    setPhoneSurface(tester);
    await pumpShell(tester);

    expect(tester.takeException(), isNull);
    expect(find.textContaining('No messages yet'), findsOneWidget);
    expect(find.byType(ChatInputBar), findsOneWidget);
    expect(find.byKey(const Key('chat_attach_button')), findsOneWidget);
  });

  testWidgets('stream error shows retry and keeps composer at 390x844', (
    tester,
  ) async {
    setPhoneSurface(tester);
    repository.failWatch = true;
    repository.watchFailure = NetworkFailure();

    await pumpShell(tester);

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('chat_stream_error')), findsOneWidget);
    expect(find.textContaining('offline'), findsOneWidget);
    expect(find.byKey(const Key('chat_stream_retry')), findsOneWidget);
    expect(find.byType(ChatInputBar), findsOneWidget);
    expect(find.byKey(const Key('chat_compose_field')), findsOneWidget);
  });
}

void _noopSend(String value) {}

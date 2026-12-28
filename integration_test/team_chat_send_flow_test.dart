import 'package:dev_hub/features/chat/domain/usecases/send_media_message_usecase.dart';
import 'package:dev_hub/features/chat/domain/usecases/send_text_message_usecase.dart';
import 'package:dev_hub/features/chat/domain/usecases/watch_messages_usecase.dart';
import 'package:dev_hub/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:dev_hub/features/chat/presentation/widgets/chat_conversation_shell.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_chat_repository.dart';
import 'helpers/test_fixtures.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('open chat, send text, fail image send then retry', (
    tester,
  ) async {
    final repository = FakeChatRepository();
    final bloc = ChatBloc(
      watchMessagesUseCase: WatchMessagesUseCase(repository),
      sendTextMessageUseCase: SendTextMessageUseCase(repository),
      sendMediaMessageUseCase: SendMediaMessageUseCase(repository),
    );
    addTearDown(() async {
      await bloc.close();
      repository.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider.value(
            value: bloc,
            child: ChatConversationShell(
              teamName: 'Core',
              workspaceId: IntegrationFixtures.workspaceId,
              teamId: '42',
              senderId: 'local-user',
              senderName: 'You',
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Ship it');
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat_compose_action')));
    await tester.pumpAndSettle();

    expect(find.text('Ship it'), findsOneWidget);

    repository.failNextMediaSend = true;
    bloc.add(
      const ChatSendMediaRequested(
        workspaceId: IntegrationFixtures.workspaceId,
        teamId: '42',
        senderId: 'local-user',
        senderName: 'You',
        type: 'image',
        mediaUrl: 'https://cdn.test/photo.jpg',
        fileName: 'photo.jpg',
        fileSizeBytes: 100,
        mimeType: 'image/jpeg',
      ),
    );
    await tester.pumpAndSettle();

    // Banner maps raw Failure text via failureMessage (no dumps).
    expect(find.text('Something went wrong. Please try again.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.byKey(const Key('chat_view_image')), findsNothing);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    // Image messages render via MediaMessageBubble, not the wire text "Photo".
    expect(find.byKey(const Key('chat_view_image')), findsOneWidget);
    expect(find.text('Something went wrong. Please try again.'), findsNothing);
  });
}

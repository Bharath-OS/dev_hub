import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/chat/chat/chat_input_bar.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/media/presentation/bloc/media_bloc.dart';
import 'package:dev_hub/features/media/presentation/widgets/file_message_content.dart';
import 'package:dev_hub/features/media/presentation/widgets/image_message_content.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/team_card.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_group_list_tile.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockMediaBloc extends Mock implements MediaBloc {}

void main() {
  final team = TeamModel(
    id: 7,
    workspaceId: 'ws-1',
    orgName: 'acme',
    name: 'Platform',
    description: '',
    avatarUrl: '',
    githubTeamSlug: 'platform',
    githubRepoName: 'app',
    githubRepoFullName: 'acme/app',
    createdAt: DateTime.utc(2026, 1, 1),
    updatedAt: DateTime.utc(2026, 1, 1),
    membersIds: const [],
    teamLeadIds: const [],
    privacy: 'secret',
    permission: 'push',
    memberCount: 3,
    repoCount: 1,
  );

  final user = UserEntity(
    id: 'u1',
    githubId: 1,
    githubUsername: 'dev',
    displayName: 'Dev',
    avatarUrl: null,
    email: 'dev@test.com',
    subscription: null,
    createdAt: DateTime.utc(2026, 1, 1),
    lastSeen: DateTime.utc(2026, 1, 1),
  );

  testWidgets('team card exposes labeled Team chat entry', (tester) async {
    final auth = _MockAuthBloc();
    when(() => auth.state).thenReturn(AuthSessionRestored(user));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());

    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider<AuthBloc>.value(
            value: auth,
            child: Center(
              child: SizedBox(
                width: 200,
                height: 180,
                child: TeamCard(
                  team: team,
                  numberOfTeams: 1,
                  onTap: () => opened = true,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('team_chat_entry')), findsOneWidget);
    expect(find.text('Team chat'), findsOneWidget);
    expect(find.byIcon(Icons.chat_bubble_outline_rounded), findsOneWidget);

    await tester.tap(find.byKey(const Key('team_chat_entry')));
    expect(opened, isTrue);
  });

  testWidgets('teams list row exposes labeled Open chat entry', (tester) async {
    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WorkspaceGroupListTile(
            title: 'Platform',
            subtitle: 'Open team chat',
            leading: const CircleAvatar(child: Text('P')),
            onTap: () => opened = true,
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('team_chat_entry')), findsOneWidget);
    expect(find.text('Open team chat'), findsOneWidget);
    expect(find.byIcon(Icons.chat_bubble_outline_rounded), findsWidgets);

    await tester.tap(find.byKey(const Key('team_chat_entry')));
    expect(opened, isTrue);
  });

  testWidgets('chat input exposes labeled attach, photo, and file controls', (
    tester,
  ) async {
    var photoTaps = 0;
    var fileTaps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatInputBar(
            teamName: 'Platform',
            onSendMessage: (_) {},
            onPickMedia: () => photoTaps++,
            onPickDocument: () => fileTaps++,
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('chat_attach_button')), findsOneWidget);
    expect(find.byTooltip('Attach photo or file'), findsOneWidget);
    expect(find.byIcon(Icons.attach_file_rounded), findsOneWidget);

    await tester.tap(find.byKey(const Key('chat_attach_button')));
    await tester.pumpAndSettle();

    expect(find.text('Share with Platform'), findsOneWidget);
    expect(find.byKey(const Key('chat_attach_photo')), findsOneWidget);
    expect(find.byKey(const Key('chat_attach_file')), findsOneWidget);
    expect(find.text('Photo'), findsOneWidget);
    expect(find.text('File'), findsOneWidget);
    expect(find.byIcon(Icons.image_outlined), findsOneWidget);
    expect(find.byIcon(Icons.description_outlined), findsOneWidget);

    await tester.tap(find.byKey(const Key('chat_attach_photo')));
    await tester.pumpAndSettle();
    expect(photoTaps, 1);

    await tester.tap(find.byKey(const Key('chat_attach_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat_attach_file')));
    await tester.pumpAndSettle();
    expect(fileTaps, 1);
  });

  testWidgets('image and file bubbles expose labeled view controls', (
    tester,
  ) async {
    final media = _MockMediaBloc();
    when(() => media.state).thenReturn(const MediaInitial());
    when(
      () => media.stream,
    ).thenAnswer((_) => Stream.value(const MediaInitial()));

    const image = ChatMessage(
      id: 'img-1',
      senderName: 'Alex',
      time: '10:00',
      isOutgoing: false,
      type: ChatMessageType.image,
      mediaUrl: null,
    );
    const file = ChatMessage(
      id: 'file-1',
      senderName: 'Alex',
      time: '10:01',
      isOutgoing: false,
      type: ChatMessageType.file,
      fileName: 'spec.pdf',
      mediaUrl: 'https://example.com/spec.pdf',
      mimeType: 'application/pdf',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider<MediaBloc>.value(
            value: media,
            child: const Column(
              children: [
                ImageMessageContent(message: image),
                FileMessageContent(message: file),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('chat_view_image')), findsOneWidget);
    expect(find.byTooltip('View image'), findsOneWidget);

    expect(find.byKey(const Key('chat_view_file')), findsOneWidget);
    expect(find.byTooltip('Open file'), findsOneWidget);
    expect(find.text('spec.pdf'), findsOneWidget);
  });
}

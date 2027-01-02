import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/calls/presentation/widgets/team_call_entry_actions.dart';
import 'package:dev_hub/features/chat/domain/entity/message_entity.dart';
import 'package:dev_hub/features/chat/domain/usecases/send_media_message_usecase.dart';
import 'package:dev_hub/features/chat/domain/usecases/send_text_message_usecase.dart';
import 'package:dev_hub/features/chat/domain/usecases/watch_messages_usecase.dart';
import 'package:dev_hub/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:dev_hub/features/media/presentation/bloc/media_bloc.dart';
import 'package:dev_hub/features/membership/bloc/watch_members_bloc/watch_members_bloc.dart';
import 'package:dev_hub/features/workspace/domain/announcement_posting.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/pages/announcement_chat_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'chat/fake_chat_repository.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockMediaBloc extends Mock implements MediaBloc {}

class _MockWatchMembersBloc extends Mock implements WatchMembersBloc {}

void main() {
  setUpAll(() {
    registerFallbackValue(const WatchAllMembersEvent('ws'));
    registerFallbackValue(const MediaRecordingCancelled());
  });

  late FakeChatRepository repository;
  late ChatBloc chatBloc;
  late _MockAuthBloc auth;
  late _MockMediaBloc media;
  late _MockWatchMembersBloc members;

  final user = UserEntity(
    id: 'firebase-member',
    githubId: 30,
    githubUsername: 'member',
    displayName: 'Member',
    avatarUrl: null,
    email: 'member@example.com',
    subscription: null,
    createdAt: DateTime.utc(2026, 1, 1),
    lastSeen: DateTime.utc(2026, 1, 1),
  );

  WorkspaceEntity workspace({
    AnnouncementPosting posting = AnnouncementPosting.admins,
  }) {
    return WorkspaceEntity(
      id: 'ws-1',
      name: 'Acme',
      orgId: 'org',
      githubOrgLogin: 'acme',
      repositoryName: 'app',
      adminId: '10',
      adminUids: const ['10'],
      memberUids: const ['10', '20', '30'],
      teamLeadIds: const ['20'],
      announcementPosting: posting,
    );
  }

  setUp(() {
    repository = FakeChatRepository(
      seed: [
        MessageEntity(
          id: 'old',
          workspaceId: 'ws-1',
          teamId: kAnnouncementChatScopeId,
          senderId: 'firebase-admin',
          senderName: 'Admin',
          type: 'text',
          text: 'Posted before this member joined',
          createdAt: DateTime.utc(2025, 1, 1),
          status: 'sent',
        ),
        MessageEntity(
          id: 'pr',
          workspaceId: 'ws-1',
          teamId: kAnnouncementChatScopeId,
          senderId: 'github',
          senderName: 'GitHub',
          type: 'pullRequest',
          text: 'PR card',
          createdAt: DateTime.utc(2025, 1, 2),
          status: 'sent',
        ),
      ],
    );
    chatBloc = ChatBloc(
      watchMessagesUseCase: WatchMessagesUseCase(repository),
      sendTextMessageUseCase: SendTextMessageUseCase(repository),
      sendMediaMessageUseCase: SendMediaMessageUseCase(repository),
    );
    auth = _MockAuthBloc();
    when(() => auth.state).thenReturn(AuthSessionRestored(user));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());
    media = _MockMediaBloc();
    when(() => media.state).thenReturn(const MediaInitial());
    when(() => media.stream).thenAnswer((_) => Stream.value(const MediaInitial()));
    when(() => media.add(any())).thenReturn(null);
    members = _MockWatchMembersBloc();
    when(() => members.state).thenReturn(const MembersLoaded([]));
    when(() => members.stream).thenAnswer(
      (_) => Stream.value(const MembersLoaded([])),
    );
    when(() => members.add(any())).thenReturn(null);
  });

  tearDown(() async {
    repository.dispose();
    await chatBloc.close();
  });

  Future<void> pumpChat(
    WidgetTester tester, {
    required WorkspaceEntity workspace,
    required String githubId,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: auth),
              BlocProvider<ChatBloc>.value(value: chatBloc),
              BlocProvider<MediaBloc>.value(value: media),
              BlocProvider<WatchMembersBloc>.value(value: members),
            ],
            child: AnnouncementChatScreen(
              workspace: workspace,
              githubId: githubId,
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

  testWidgets('new members see earlier announcement messages', (tester) async {
    await pumpChat(
      tester,
      workspace: workspace(posting: AnnouncementPosting.everyone),
      githubId: '30',
    );

    expect(find.text('Posted before this member joined'), findsOneWidget);
    expect(find.text('PR card'), findsNothing);
  });

  testWidgets('announcement chat hides tasks, kanban, calls, and files', (
    tester,
  ) async {
    await pumpChat(
      tester,
      workspace: workspace(posting: AnnouncementPosting.everyone),
      githubId: '30',
    );

    expect(find.text('Tasks'), findsNothing);
    expect(find.text('Kanban'), findsNothing);
    expect(find.byKey(TeamCallEntryActions.voiceKey), findsNothing);
    expect(find.byKey(TeamCallEntryActions.videoKey), findsNothing);
    expect(find.byKey(const Key('chat_compose_field')), findsOneWidget);
    expect(find.byKey(const Key('chat_attach_button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('chat_attach_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('chat_attach_photo')), findsOneWidget);
    expect(find.byKey(const Key('chat_attach_file')), findsNothing);
    expect(find.byKey(const Key('chat_attach_task')), findsNothing);
  });

  testWidgets('members cannot compose when only admins can post', (
    tester,
  ) async {
    await pumpChat(tester, workspace: workspace(), githubId: '30');

    expect(find.byKey(const Key('chat_compose_field')), findsNothing);
    expect(find.byKey(const Key('announcement-composer-locked')), findsOneWidget);
    expect(
      find.text('Only workspace admins can message in Announcements.'),
      findsOneWidget,
    );
  });
}

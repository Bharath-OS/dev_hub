import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/chat/domain/usecases/send_media_message_usecase.dart';
import 'package:dev_hub/features/chat/domain/usecases/send_text_message_usecase.dart';
import 'package:dev_hub/features/chat/domain/usecases/watch_messages_usecase.dart';
import 'package:dev_hub/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:dev_hub/features/media/presentation/bloc/media_bloc.dart';
import 'package:dev_hub/features/membership/bloc/membership_bloc.dart';
import 'package:dev_hub/features/membership/bloc/watch_team_members_bloc/watch_team_members_bloc.dart';
import 'package:dev_hub/features/notifications/data/notification_preferences_repository.dart';
import 'package:dev_hub/features/notifications/data/user_notification_preferences_datasource.dart';
import 'package:dev_hub/features/notifications/presentation/providers/notification_providers.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:dev_hub/features/teams_management/presentation/pages/team_chat_screen.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../integration_test/helpers/fake_issue_repository.dart';
import '../integration_test/helpers/task_provider_overrides.dart';
import 'chat/fake_chat_repository.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockWorkspaceBloc extends Mock implements WorkspaceBloc {}

class _MockMembershipBloc extends Mock implements MembershipBloc {}

class _MockWatchTeamMembersBloc extends Mock implements WatchTeamMembersBloc {}

class _MockMediaBloc extends Mock implements MediaBloc {}

class _FakeNotificationPrefsDatasource
    implements UserNotificationPreferencesDatasource {
  @override
  Future<Map<String, dynamic>> readUserFields(String userId) async => {};

  @override
  Future<void> mergeUserFields(
    String userId,
    Map<String, dynamic> fields,
  ) async {}
}

void main() {
  setUpAll(() {
    registerFallbackValue(
      const WatchTeamMembersStarted(workspaceId: 'w', teamId: 't'),
    );
    registerFallbackValue(const MediaRecordingCancelled());
  });

  late FakeChatRepository chatRepository;
  late ChatBloc chatBloc;
  late _MockAuthBloc auth;
  late _MockWatchTeamMembersBloc watchMembers;
  late _MockMediaBloc media;

  final user = UserEntity(
    id: 'local-user',
    githubId: 99,
    githubUsername: 'dev',
    displayName: 'Dev',
    avatarUrl: null,
    email: 'dev@test.com',
    subscription: null,
    createdAt: DateTime.utc(2026, 1, 1),
    lastSeen: DateTime.utc(2026, 1, 1),
  );

  final team = TeamModel(
    id: 42,
    workspaceId: 'ws-test',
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
    memberCount: 1,
    repoCount: 1,
  );

  setUp(() {
    chatRepository = FakeChatRepository();
    chatBloc = ChatBloc(
      watchMessagesUseCase: WatchMessagesUseCase(chatRepository),
      sendTextMessageUseCase: SendTextMessageUseCase(chatRepository),
      sendMediaMessageUseCase: SendMediaMessageUseCase(chatRepository),
    );

    auth = _MockAuthBloc();
    when(() => auth.state).thenReturn(AuthSessionRestored(user));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());

    watchMembers = _MockWatchTeamMembersBloc();
    when(() => watchMembers.state).thenReturn(
      const WatchTeamMembersLoaded([]),
    );
    when(() => watchMembers.stream).thenAnswer(
      (_) => Stream.value(const WatchTeamMembersLoaded([])),
    );

    media = _MockMediaBloc();
    when(() => media.state).thenReturn(const MediaInitial());
    when(() => media.stream).thenAnswer(
      (_) => Stream.value(const MediaInitial()),
    );
  });

  tearDown(() async {
    chatRepository.dispose();
    await chatBloc.close();
  });

  Future<void> pumpTeamChat(WidgetTester tester) async {
    final issueRepo = FakeIssueRepository();
    final workspace = _MockWorkspaceBloc();
    when(() => workspace.state).thenReturn(WorkspaceInitial());
    when(() => workspace.stream).thenAnswer((_) => const Stream.empty());

    final membership = _MockMembershipBloc();
    when(() => membership.state).thenReturn(MembershipInitial());
    when(() => membership.stream).thenAnswer((_) => const Stream.empty());

    when(() => watchMembers.add(any())).thenReturn(null);
    when(() => media.add(any())).thenReturn(null);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationPreferencesRepositoryProvider.overrideWith(
            (ref) => NotificationPreferencesRepository(
              _FakeNotificationPrefsDatasource(),
            ),
          ),
          incomingTeamCallsProvider.overrideWith(
            (ref, key) => Stream.value(const []),
          ),
          ...taskTestOverrides(issueRepo),
        ],
        child: MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: auth),
              BlocProvider<ChatBloc>.value(value: chatBloc),
              BlocProvider<MediaBloc>.value(value: media),
              BlocProvider<WatchTeamMembersBloc>.value(value: watchMembers),
              BlocProvider<WorkspaceBloc>.value(value: workspace),
              BlocProvider<MembershipBloc>.value(value: membership),
            ],
            child: TeamChatScreen(team: team),
          ),
        ),
      ),
    );
  }

  testWidgets('shows send failure banner and retries without snackbar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpTeamChat(tester);
  Future<void> waitForChatLoaded() => tester.runAsync(() async {
        chatBloc.add(
          ChatWatchStarted(
            workspaceId: team.workspaceId,
            teamId: team.id.toString(),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 80));
      });

    await tester.pump();
    await waitForChatLoaded();
    await tester.pump();
    expect(chatBloc.state, isA<ChatLoaded>());

    chatRepository.failNextTextSend = true;
    chatBloc.add(
      ChatSendTextRequested(
        workspaceId: team.workspaceId,
        teamId: team.id.toString(),
        senderId: user.id,
        senderName: user.displayName,
        text: 'retry me',
      ),
    );
    await tester.pump();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 80));
    });
    await tester.pump();

    expect(chatRepository.textSendAttempts, 1);
    final sendError = (chatBloc.state as ChatLoaded).sendError;
    expect(sendError, isNotNull);
    expect(sendError!.toLowerCase(), contains('offline'));
    expect(find.text(sendError), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('retry me'), findsNothing);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 80));
    });
    await tester.pump();

    expect(find.text('retry me'), findsOneWidget);
    expect(find.text(sendError), findsNothing);
    expect(chatRepository.textSendAttempts, 2);
  });
}
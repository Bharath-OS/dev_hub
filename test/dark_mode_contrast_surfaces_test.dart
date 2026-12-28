import 'dart:math' as math;

import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/theme.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/chat/params/chat_params.dart';
import 'package:dev_hub/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:dev_hub/features/chat/presentation/widgets/chat_send_failure_banner.dart';
import 'package:dev_hub/features/github_app/data/model/github_app_installation_model.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/domain/repository/github_app_repository.dart';
import 'package:dev_hub/features/github_app/domain/usecases/github_app_usecases.dart';
import 'package:dev_hub/features/github_app/presentation/providers/github_app_providers.dart';
import 'package:dev_hub/features/github_app/presentation/widgets/github_app_status_card.dart';
import 'package:dev_hub/features/membership/bloc/watch_members_bloc/watch_members_bloc.dart';
import 'package:dev_hub/features/milestone/bloc/watch_milestones_bloc/watch_milestones_bloc.dart';
import 'package:dev_hub/features/milestone/domain/entity/milestone_entity.dart';
import 'package:dev_hub/features/milestone/presentation/create_edit_milestone_sheet.dart';
import 'package:dev_hub/features/milestone/presentation/widgets/milestone_list_tile.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';
import 'package:dev_hub/features/stakeholders/domain/repository/stakeholder_repository.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/invite_stakeholders_usecase.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/reinvite_stakeholder_usecase.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/watch_stakeholders_usecase.dart';
import 'package:dev_hub/features/stakeholders/presentation/pages/workspace_stakeholders_screen.dart';
import 'package:dev_hub/features/stakeholders/presentation/providers/stakeholders_providers.dart';
import 'package:dev_hub/features/auth/presentation/pages/member_only_screen.dart';
import 'package:dev_hub/features/auth/presentation/pages/no_organization_screen.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/presentation/create_task_bottom_sheet.dart';
import 'package:dev_hub/features/task_management/presentation/task_detail_screen.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_list_tile.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_priority_styles.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_status_actions.dart';
import 'package:dev_hub/features/task_management/providers/live_task_provider.dart';
import 'package:dev_hub/features/task_management/providers/task_activity_provider.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_app_bar.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_nav_bar.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

double _luminance(Color color) {
  double channel(double value) {
    return value <= 0.03928
        ? value / 12.92
        : math.pow((value + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel(color.r) +
      0.7152 * channel(color.g) +
      0.0722 * channel(color.b);
}

double _contrast(Color a, Color b) {
  final lighter = math.max(_luminance(a), _luminance(b));
  final darker = math.min(_luminance(a), _luminance(b));
  return (lighter + 0.05) / (darker + 0.05);
}

bool _isDark(Color color) => _luminance(color) < 0.25;

Widget _darkApp({required Widget home}) {
  return ProviderScope(
    child: MaterialApp(
      theme: AppTheme.appTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      home: home,
    ),
  );
}

MilestoneEntity _milestone() => MilestoneEntity(
  id: 'm1',
  workspaceId: 'ws-1',
  title: 'MVP Launch',
  description: 'Ship the first release',
  state: 'open',
  openIssueCount: 3,
  closedIssueCount: 1,
  owner: 'acme',
  repo: 'app',
  createdBy: '1',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  dueDate: DateTime(2026, 6, 1),
);

TeamModel _team() => TeamModel(
  id: 7,
  workspaceId: 'ws-1',
  orgName: 'acme',
  name: 'Platform',
  description: '',
  avatarUrl: '',
  githubTeamSlug: 'platform',
  githubRepoName: 'app',
  githubRepoFullName: 'acme/app',
  createdAt: DateTime.utc(2026),
  updatedAt: DateTime.utc(2026),
  membersIds: const ['1'],
  teamLeadIds: const ['1'],
  privacy: 'closed',
  permission: 'push',
  memberCount: 1,
  repoCount: 1,
);

WorkspaceEntity _workspace() => WorkspaceEntity(
  id: 'ws-1',
  name: 'Alpha Hub',
  adminId: '42',
  adminUids: const ['42'],
  orgId: '1',
  githubOrgLogin: 'acme',
  repositoryName: 'app',
);

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockMembersBloc extends Mock implements WatchMembersBloc {}

class _MockMilestonesBloc extends Mock implements WatchMilestonesBloc {}

class _MockChatBloc extends Mock implements ChatBloc {}

class _MockWorkspaceBloc extends Mock implements WorkspaceBloc {}

TasksEntity _task({
  TaskPriority priority = TaskPriority.high,
  TaskStatus status = TaskStatus.created,
}) => TasksEntity(
  id: 't1',
  title: 'Dark mode chip task',
  description: 'Ensure priority chips contrast',
  assignees: const [],
  priority: priority,
  workspaceId: 'ws-1',
  teamId: 7,
  status: status,
  createdAt: DateTime.utc(2026, 1, 1),
);

UserEntity _user() => UserEntity(
  id: 'uid',
  githubId: 1,
  githubUsername: 'sam',
  displayName: 'Sam',
  avatarUrl: null,
  email: 'sam@example.com',
  currentOrganizationLogin: 'acme',
  subscription: null,
  createdAt: DateTime(2026),
  lastSeen: DateTime(2026),
);

class _GitHubRepo implements GitHubAppRepository {
  @override
  Stream<GitHubAppInstallationEntity> watchInstallation(String workspaceId) =>
      Stream.value(const GitHubAppInstallationModel());

  @override
  Future<Either<Failure, String>> prepareInstallUrl(String workspaceId) async =>
      right('https://example.com');

  @override
  Future<Either<Failure, GitHubAppInstallationEntity>> refreshInstallation(
    String workspaceId,
  ) async => right(const GitHubAppInstallationModel());

  @override
  Future<Either<Failure, int>> syncTeam({
    required String workspaceId,
    required String teamId,
  }) async => right(0);
}

class _StakeholderRepo implements StakeholderRepository {
  _StakeholderRepo(this._stream);

  final Stream<List<StakeholderEntity>> _stream;

  @override
  Future<void> inviteStakeholders({
    required String workspaceId,
    required String workspaceName,
    required String invitedByUid,
    String invitedByDisplayName = '',
    required List<String> emails,
  }) async {}

  @override
  Future<void> reinviteStakeholder({
    required String workspaceId,
    required String stakeholderId,
  }) async {}

  @override
  Future<void> resendStakeholderInvite({
    required String workspaceId,
    required String stakeholderId,
  }) async {}

  @override
  Future<void> revokeStakeholderInvite({
    required String workspaceId,
    required String stakeholderId,
  }) async {}

  @override
  Stream<List<StakeholderEntity>> watchStakeholders({
    required String workspaceId,
  }) => _stream;
}

void main() {
  testWidgets('milestones tile uses dark card and readable title in dark mode', (
    tester,
  ) async {
    await tester.pumpWidget(
      _darkApp(
        home: Scaffold(
          backgroundColor: AppTheme.darkTheme.scaffoldBackgroundColor,
          body: MilestoneListTile(milestone: _milestone(), canManage: false),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final material = tester.widget<Material>(
      find.descendant(
        of: find.byType(MilestoneListTile),
        matching: find.byType(Material),
      ).first,
    );
    expect(_isDark(material.color!), isTrue);
    expect(material.color, isNot(AppColors.white));

    final title = tester.widget<Text>(find.text('MVP Launch'));
    final bg = material.color!;
    expect(_contrast(title.style!.color!, bg), greaterThanOrEqualTo(4.5));
  });

  testWidgets('milestone create sheet labels are readable in dark mode', (
    tester,
  ) async {
    await tester.pumpWidget(
      _darkApp(
        home: Scaffold(
          body: CreateEditMilestoneSheet(
            workspaceId: 'ws-1',
            owner: 'acme',
            repo: 'app',
            createdBy: '1',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final sheetContext = tester.element(find.byType(CreateEditMilestoneSheet));
    expect(_isDark(AppColors.pageOf(sheetContext)), isTrue);

    final title = tester.widget<Text>(find.text('New milestone'));
    expect(title.style?.color, AppColors.darkOnSurface);
    expect(
      _contrast(title.style!.color!, AppColors.darkSurface),
      greaterThanOrEqualTo(4.5),
    );

    final label = tester.widget<Text>(find.text('Title'));
    expect(
      _contrast(label.style!.color!, AppColors.darkSurface),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('create task sheet labels and priority chips contrast in dark', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final auth = _MockAuthBloc();
    final members = _MockMembersBloc();
    final milestones = _MockMilestonesBloc();
    when(() => auth.state).thenReturn(
      AuthSuccess(
        UserEntity(
          id: 'uid',
          githubId: 1,
          githubUsername: 'sam',
          displayName: 'Sam',
          avatarUrl: null,
          email: 'sam@example.com',
          currentOrganizationLogin: 'acme',
          subscription: null,
          createdAt: DateTime(2026),
          lastSeen: DateTime(2026),
        ),
      ),
    );
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());
    when(() => members.state).thenReturn(const MembersLoaded([]));
    when(() => members.stream).thenAnswer((_) => const Stream.empty());
    when(() => milestones.state).thenReturn(
      const WatchMilestonesLoaded(milestones: [], workspaceId: 'ws-1'),
    );
    when(() => milestones.stream).thenAnswer((_) => const Stream.empty());
    registerFallbackValue(WatchAllMembersEvent('ws-1'));
    registerFallbackValue(WatchAllMilestonesEvent('ws-1'));
    when(() => members.add(any())).thenReturn(null);
    when(() => milestones.add(any())).thenReturn(null);

    await tester.pumpWidget(
      _darkApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MultiBlocProvider(
              providers: [
                BlocProvider<AuthBloc>.value(value: auth),
                BlocProvider<WatchMembersBloc>.value(value: members),
                BlocProvider<WatchMilestonesBloc>.value(value: milestones),
              ],
              child: CreateTaskBottomSheet(team: _team()),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(CreateTaskBottomSheet));
    expect(_isDark(AppColors.pageOf(context)), isTrue);
    expect(_isDark(AppColors.cardOf(context)), isTrue);

    final titleLabel = tester.widget<RichText>(
      find.byWidgetPredicate(
        (w) =>
            w is RichText &&
            w.text.toPlainText().contains('Task Title'),
      ),
    );
    final labelColor = titleLabel.text.style?.color;
    expect(labelColor, isNotNull);
    expect(labelColor, isNot(AppColors.primary));
    expect(
      _contrast(labelColor!, AppColors.cardOf(context)),
      greaterThanOrEqualTo(4.5),
    );

    for (final priority in TaskPriority.values) {
      final style = TaskPriorityStyles.of(context, priority);
      expect(_isDark(style.background), isTrue);
      expect(
        _contrast(style.accent, style.background),
        greaterThanOrEqualTo(4.5),
      );
      expect(find.text(style.label), findsOneWidget);
    }
  });

  testWidgets('task status outlined action meets contrast in dark mode', (
    tester,
  ) async {
    await tester.pumpWidget(
      _darkApp(
        home: Scaffold(
          backgroundColor: AppColors.darkSurface,
          body: TaskStatusActions(
            status: TaskStatus.started,
            enabled: true,
            onTransition: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mark in progress'), findsOneWidget);
    final label = tester.widget<Text>(find.text('Mark in progress'));
    expect(label.style?.color, AppColors.darkPrimary);
    expect(
      _contrast(label.style!.color!, AppColors.darkSurface),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('task list priority chip contrasts against its real background', (
    tester,
  ) async {
    await tester.pumpWidget(
      _darkApp(
        home: Scaffold(
          backgroundColor: AppColors.darkScaffold,
          body: TaskListTile(
            task: _task(priority: TaskPriority.high),
            onTap: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final ctx = tester.element(find.byType(TaskListTile));
    expect(_isDark(AppColors.pageOf(ctx)), isTrue);
    expect(_isDark(AppColors.cardOf(ctx)), isTrue);

    final style = TaskPriorityStyles.of(ctx, TaskPriority.high);
    expect(find.text(style.label), findsOneWidget);
    final label = tester.widget<Text>(find.text(style.label));
    expect(label.style?.color, style.accent);
    expect(
      _contrast(style.accent, style.background),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrast(label.style!.color!, style.background),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('task detail header chips contrast on real card surface', (
    tester,
  ) async {
    final auth = _MockAuthBloc();
    final members = _MockMembersBloc();
    final workspace = _MockWorkspaceBloc();
    when(() => auth.state).thenReturn(AuthSuccess(_user()));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());
    when(() => members.state).thenReturn(const MembersLoaded([]));
    when(() => members.stream).thenAnswer((_) => const Stream.empty());
    when(() => workspace.state).thenReturn(WorkspaceInitial());
    when(() => workspace.stream).thenAnswer((_) => const Stream.empty());
    registerFallbackValue(WatchAllMembersEvent('ws-1'));
    when(() => members.add(any())).thenReturn(null);

    final task = _task(priority: TaskPriority.high);
    final liveKey = LiveTaskKey(
      workspaceId: 'ws-1',
      teamId: '7',
      taskId: task.id,
    );
    final activityKey = TaskActivityKey(
      workspaceId: 'ws-1',
      teamId: '7',
      issueId: task.id,
    );
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: auth),
              BlocProvider<WatchMembersBloc>.value(value: members),
              BlocProvider<WorkspaceBloc>.value(value: workspace),
            ],
            child: TaskDetailScreen(
              team: _team(),
              task: task,
              githubUsername: 'sam',
            ),
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          liveTaskProvider(liveKey).overrideWith((ref) => Stream.value(task)),
          taskActivitiesProvider(
            activityKey,
          ).overrideWith((ref) => Stream.value(const [])),
        ],
        child: MaterialApp.router(
          theme: AppTheme.appTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.dark,
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    final screenCtx = tester.element(find.byType(TaskDetailScreen));
    expect(_isDark(AppColors.pageOf(screenCtx)), isTrue);
    expect(_isDark(AppColors.cardOf(screenCtx)), isTrue);

    final highChip = tester.widget<Text>(find.text('HIGH'));
    expect(highChip.style!.color, AppColors.accentOf(screenCtx));
    // Measure label against the actual card surface the chip sits on.
    expect(
      _contrast(highChip.style!.color!, AppColors.cardOf(screenCtx)),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('main screens stay dark with readable body text', (tester) async {
    final auth = _MockAuthBloc();
    when(() => auth.state).thenReturn(AuthSuccess(_user()));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());

    Future<void> expectDarkScaffold(Widget home, Finder anchor) async {
      await tester.pumpWidget(
        _darkApp(
          home: BlocProvider<AuthBloc>.value(value: auth, child: home),
        ),
      );
      await tester.pump();
      final ctx = tester.element(anchor);
      expect(_isDark(AppColors.pageOf(ctx)), isTrue);
      expect(_isDark(Theme.of(ctx).scaffoldBackgroundColor), isTrue);
      expect(
        _contrast(AppColors.headingOf(ctx), AppColors.pageOf(ctx)),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(AppColors.mutedOf(ctx), AppColors.pageOf(ctx)),
        greaterThanOrEqualTo(4.5),
      );
    }

    await expectDarkScaffold(
      MemberOnlyScreen(user: _user()),
      find.byType(MemberOnlyScreen),
    );
    await expectDarkScaffold(
      NoOrganizationScreen(user: _user()),
      find.byType(NoOrganizationScreen),
    );

    await tester.pumpWidget(
      _darkApp(
        home: BlocProvider<AuthBloc>.value(
          value: auth,
          child: Scaffold(
            appBar: CustomAppBar(actions: const [SizedBox.shrink()]),
            body: const Center(child: Text('workspaces-body')),
            bottomNavigationBar: CustomNavBar(currentIndex: 0),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final shellCtx = tester.element(find.byType(CustomNavBar));
    expect(_isDark(AppColors.cardOf(shellCtx)), isTrue);
    expect(
      _contrast(AppColors.accentOf(shellCtx), AppColors.cardOf(shellCtx)),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('chat retry action contrasts on error banner in dark mode', (
    tester,
  ) async {
    final chat = _MockChatBloc();
    when(() => chat.state).thenReturn(
      ChatLoaded(
        messages: const [],
        workspaceId: 'ws-1',
        teamId: '7',
        sendError: 'Could not send message',
        pendingRetry: const ChatFailedTextSend(
          SendTextMessageParams(
            workspaceId: 'ws-1',
            teamId: '7',
            senderId: 'u1',
            senderName: 'Dev',
            text: 'hello',
          ),
        ),
      ),
    );
    when(() => chat.stream).thenAnswer((_) => const Stream.empty());

    await tester.pumpWidget(
      _darkApp(
        home: Scaffold(
          body: BlocProvider<ChatBloc>.value(
            value: chat,
            child: const ChatSendFailureBanner(),
          ),
        ),
      ),
    );
    await tester.pump();

    final retry = tester.widget<Text>(find.text('Retry'));
    expect(retry.style?.color, AppColors.darkOnErrorContainer);
    expect(
      _contrast(retry.style!.color!, AppColors.darkErrorContainer),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('GitHub refresh status uses accent in dark mode', (tester) async {
    final repo = _GitHubRepo();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          watchGitHubAppInstallationUseCaseProvider.overrideWithValue(
            WatchGitHubAppInstallationUseCase(repo),
          ),
          prepareGitHubAppInstallUseCaseProvider.overrideWithValue(
            PrepareGitHubAppInstallUseCase(repo),
          ),
          refreshGitHubAppInstallationUseCaseProvider.overrideWithValue(
            RefreshGitHubAppInstallationUseCase(repo),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.appTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.dark,
          home: const Scaffold(
            body: GitHubAppStatusCard(workspaceId: 'ws'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final refresh = tester.widget<Text>(find.text('Refresh status'));
    expect(refresh.style?.color, AppColors.darkPrimary);
    expect(
      _contrast(refresh.style!.color!, AppColors.darkSurface),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('stakeholders screen stays dark with readable cooldown', (
    tester,
  ) async {
    final auth = _MockAuthBloc();
    when(() => auth.state).thenReturn(
      AuthSuccess(
        UserEntity(
          id: 'firebase-admin',
          githubId: 42,
          githubUsername: 'admin',
          displayName: 'Admin',
          email: 'admin@example.com',
          avatarUrl: null,
          subscription: null,
          createdAt: DateTime(2026),
          lastSeen: DateTime(2026),
        ),
      ),
    );
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());

    final pending = StakeholderEntity(
      id: 'stk-1',
      email: 'pending@example.com',
      status: StakeholderStatus.pending,
      inviteToken: 'tok',
      workspaceName: 'Test',
      invitedBy: 'uid',
      invitedAt: DateTime(2026, 1, 1),
      lastNotifiedAt: DateTime.now(),
    );
    final repo = _StakeholderRepo(Stream.value([pending]));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          watchStakeholdersUseCaseProvider.overrideWithValue(
            WatchStakeholdersUseCase(repo),
          ),
          inviteStakeholdersUseCaseProvider.overrideWithValue(
            InviteStakeholdersUseCase(repo),
          ),
          reinviteStakeholderUseCaseProvider.overrideWithValue(
            ReinviteStakeholderUseCase(repo),
          ),
        ],
        child: BlocProvider<AuthBloc>.value(
          value: auth,
          child: MaterialApp(
            theme: AppTheme.appTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.dark,
            home: WorkspaceStakeholdersScreen(workspace: _workspace()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final screenContext = tester.element(
      find.byType(WorkspaceStakeholdersScreen),
    );
    expect(_isDark(AppColors.pageOf(screenContext)), isTrue);

    final cooldown = find.textContaining('Resend in');
    expect(cooldown, findsOneWidget);
    final label = tester.widget<Text>(cooldown);
    expect(
      _contrast(label.style!.color!, AppColors.darkSurface),
      greaterThanOrEqualTo(4.5),
    );
  });
}

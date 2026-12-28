import 'dart:math' as math;

import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/theme.dart';
import 'package:dev_hub/shared/domain/usecase/select_profile_picture_use_case.dart';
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
import 'package:dev_hub/features/auth/presentation/pages/splash_screen.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/media/domain/entity/media_kind.dart';
import 'package:dev_hub/features/media/presentation/widgets/audio_message_content.dart';
import 'package:dev_hub/features/media/presentation/widgets/media_sender_avatar.dart';
import 'package:dev_hub/features/media/presentation/widgets/media_upload_banner.dart';
import 'package:dev_hub/features/media/presentation/widgets/voice_recording_bar.dart';
import 'package:dev_hub/features/media/presentation/widgets/voice_waveform.dart';
import 'package:dev_hub/features/milestone/presentation/milestone_list_screen.dart';
import 'package:dev_hub/features/profile/presentation/widgets/logout_section.dart';
import 'package:dev_hub/features/subscription/presentation/paywall/paywall_content.dart';
import 'package:dev_hub/features/subscription/presentation/widgets/upgrade_to_pro_banner.dart';
import 'package:dev_hub/features/workspace/domain/workspace_task_progress.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_detail_app_bar.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_overall_progress_card.dart';
import 'package:dev_hub/shared/presentation/bloc/picture_bloc/image_picker_bloc.dart';
import 'package:dev_hub/shared/presentation/widgets/entity_avatar_upload_field.dart';
import 'helpers/subscription_test_doubles.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/presentation/create_task_bottom_sheet.dart';
import 'package:dev_hub/features/task_management/presentation/task_detail_screen.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_list_tile.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_priority_styles.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_status_actions.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_view_toggle.dart';
import 'package:dev_hub/features/task_management/providers/live_task_provider.dart';
import 'package:dev_hub/features/task_management/providers/task_activity_provider.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_tabs.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_app_bar.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_nav_bar.dart';
import 'package:dev_hub/shared/presentation/widgets/primary_button.dart';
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

Color? _colorFromWidget(Widget widget) {
  if (widget is ColoredBox && widget.color.a > 0) return widget.color;
  if (widget is Material && widget.color != null && widget.color!.a > 0) {
    return widget.color;
  }
  if (widget is DecoratedBox) {
    final decoration = widget.decoration;
    if (decoration is BoxDecoration &&
        decoration.color != null &&
        decoration.color!.a > 0) {
      return decoration.color;
    }
  }
  if (widget is Container) {
    final color = widget.color;
    if (color != null && color.a > 0) return color;
    final decoration = widget.decoration;
    if (decoration is BoxDecoration &&
        decoration.color != null &&
        decoration.color!.a > 0) {
      return decoration.color;
    }
  }
  if (widget is Scaffold && widget.backgroundColor != null) {
    return widget.backgroundColor;
  }
  return null;
}

/// Walks ancestors for painted backgrounds and alpha-blends translucent
/// layers (e.g. chip tint 0.16) onto the next opaque surface.
Color? _ancestorBackground(Element element) {
  final layers = <Color>[];
  element.visitAncestorElements((ancestor) {
    final color = _colorFromWidget(ancestor.widget);
    if (color == null) return true;
    layers.add(color);
    // Stop once we have an opaque underlay to composite onto.
    return color.a < 0.999;
  });
  if (layers.isEmpty) return null;
  var result = layers.last;
  for (var i = layers.length - 2; i >= 0; i--) {
    result = Color.alphaBlend(layers[i], result);
  }
  return result;
}

Color _requireAncestorBackground(Element element) {
  final bg = _ancestorBackground(element);
  expect(bg, isNotNull, reason: 'No painted ancestor background for $element');
  return bg!;
}

Widget _darkApp({required Widget home}) {
  return _themedApp(themeMode: ThemeMode.dark, home: home);
}

Widget _themedApp({required ThemeMode themeMode, required Widget home}) {
  return ProviderScope(
    child: MaterialApp(
      theme: AppTheme.appTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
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

class _MockSelectPicture extends Mock implements SelectProfilePictureUseCase {}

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
  testWidgets(
    'milestones tile uses dark card and readable title in dark mode',
    (tester) async {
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
        find
            .descendant(
              of: find.byType(MilestoneListTile),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(_isDark(material.color!), isTrue);
      expect(material.color, isNot(AppColors.white));

      final title = tester.widget<Text>(find.text('MVP Launch'));
      final bg = material.color!;
      expect(_contrast(title.style!.color!, bg), greaterThanOrEqualTo(4.5));
    },
  );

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
        (w) => w is RichText && w.text.toPlainText().contains('Task Title'),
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

    final style = TaskPriorityStyles.resolveForBrightness(
      TaskPriority.high,
      Brightness.dark,
    );
    final labelFinder = find.text(style.label);
    expect(labelFinder, findsOneWidget);
    final labelEl = tester.element(labelFinder);
    final label = tester.widget<Text>(labelFinder);
    final fg = label.style!.color!;
    final bg = _requireAncestorBackground(labelEl);
    expect(_contrast(fg, bg), greaterThanOrEqualTo(4.5));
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

    final highFinder = find.text('HIGH');
    expect(highFinder, findsOneWidget);
    final highEl = tester.element(highFinder);
    final highChip = tester.widget<Text>(highFinder);
    final fg = highChip.style!.color!;
    final bg = _requireAncestorBackground(highEl);
    expect(_contrast(fg, bg), greaterThanOrEqualTo(4.5));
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
      expect(_isDark(Theme.of(ctx).scaffoldBackgroundColor), isTrue);
      final texts = find.descendant(of: anchor, matching: find.byType(Text));
      expect(texts, findsWidgets);
      final firstText = texts.first;
      final textEl = tester.element(firstText);
      final text = tester.widget<Text>(firstText);
      final fg =
          text.style?.color ??
          DefaultTextStyle.of(textEl).style.color ??
          AppColors.headingOf(textEl);
      final bg = _requireAncestorBackground(textEl);
      expect(_contrast(fg, bg), greaterThanOrEqualTo(4.5));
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
    final bodyEl = tester.element(find.text('workspaces-body'));
    final bodyText = tester.widget<Text>(find.text('workspaces-body'));
    final bodyFg =
        bodyText.style?.color ??
        DefaultTextStyle.of(bodyEl).style.color ??
        AppColors.headingOf(bodyEl);
    expect(
      _contrast(bodyFg, _requireAncestorBackground(bodyEl)),
      greaterThanOrEqualTo(4.5),
    );

    final nav = tester.widget<BottomNavigationBar>(
      find.byType(BottomNavigationBar),
    );
    final navBg =
        nav.backgroundColor ??
        AppColors.cardOf(tester.element(find.byType(CustomNavBar)));
    expect(_contrast(nav.selectedItemColor!, navBg), greaterThanOrEqualTo(3.0));
    expect(
      _contrast(nav.unselectedItemColor!, navBg),
      greaterThanOrEqualTo(3.0),
    );
  });

  testWidgets('dark primary fills use onPrimaryFillOf, not white', (
    tester,
  ) async {
    await tester.pumpWidget(
      _darkApp(
        home: const Scaffold(
          body: Padding(
            padding: EdgeInsets.all(16),
            child: PrimaryButton(text: 'Continue'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final labelEl = tester.element(find.text('Continue'));
    final label = tester.widget<Text>(find.text('Continue'));
    final fg = label.style!.color!;
    final bg = _requireAncestorBackground(labelEl);
    expect(fg, isNot(AppColors.white));
    expect(
      fg,
      AppColors.onPrimaryFillOf(tester.element(find.text('Continue'))),
    );
    expect(_contrast(fg, bg), greaterThanOrEqualTo(4.5));
  });

  testWidgets('task status primary action contrasts on fill in dark', (
    tester,
  ) async {
    await tester.pumpWidget(
      _darkApp(
        home: Scaffold(
          body: TaskStatusActions(
            status: TaskStatus.created,
            enabled: true,
            onTransition: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final labelFinder = find.textContaining('Mark');
    expect(labelFinder, findsWidgets);
    final labelEl = tester.element(labelFinder.first);
    final label = tester.widget<Text>(labelFinder.first);
    expect(
      _contrast(label.style!.color!, _requireAncestorBackground(labelEl)),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('task view toggle selected chip contrasts in dark', (
    tester,
  ) async {
    await tester.pumpWidget(
      _darkApp(
        home: Scaffold(body: TaskViewToggle(board: true, onChanged: (_) {})),
      ),
    );
    await tester.pumpAndSettle();
    final kanban = find.text('Kanban');
    final el = tester.element(kanban);
    final text = tester.widget<Text>(kanban);
    expect(
      _contrast(text.style!.color!, _requireAncestorBackground(el)),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('logout error icon contrasts on error container in dark', (
    tester,
  ) async {
    await tester.pumpWidget(
      _darkApp(home: const Scaffold(body: LogoutSection())),
    );
    await tester.pumpAndSettle();
    final iconFinder = find.byIcon(Icons.logout_rounded);
    expect(iconFinder, findsOneWidget);
    final iconEl = tester.element(iconFinder);
    final icon = tester.widget<Icon>(iconFinder);
    expect(
      _contrast(icon.color!, _requireAncestorBackground(iconEl)),
      greaterThanOrEqualTo(3.0),
    );
  });

  testWidgets('media sender avatar initials contrast in dark', (tester) async {
    await tester.pumpWidget(
      _darkApp(
        home: const Scaffold(
          body: Center(child: MediaSenderAvatar(name: 'Dev')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final initial = find.text('D');
    final el = tester.element(initial);
    final text = tester.widget<Text>(initial);
    expect(
      _contrast(text.style!.color!, _requireAncestorBackground(el)),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('workspace tabs labels contrast in dark', (tester) async {
    await tester.pumpWidget(
      _darkApp(
        home: DefaultTabController(
          length: WorkspaceTabs.tabs.length,
          child: Builder(
            builder: (context) {
              final controller = DefaultTabController.of(context);
              return Scaffold(
                appBar: WorkspaceTabs(controller: controller),
                body: const SizedBox.shrink(),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final overview = find.text('Overview');
    final el = tester.element(overview);
    final tabBar = tester.widget<TabBar>(find.byType(TabBar));
    final bg = _requireAncestorBackground(el);
    expect(_contrast(tabBar.labelColor!, bg), greaterThanOrEqualTo(4.5));
    expect(
      _contrast(tabBar.unselectedLabelColor!, bg),
      greaterThanOrEqualTo(4.5),
    );
  });

  test(
    'contrastingOn picks higher-contrast foreground for translucent fills',
    () {
      for (final underlay in [AppColors.white, AppColors.darkSurface]) {
        for (final fill in AppColors.teamAvatarPalette) {
          final translucent = fill.withValues(alpha: 0.85);
          final fg = AppColors.contrastingOn(translucent, underlay: underlay);
          final effective = Color.alphaBlend(translucent, underlay);
          final whiteRatio = _contrast(AppColors.white, effective);
          final darkRatio = _contrast(AppColors.onSurface, effective);
          final expected = whiteRatio >= darkRatio
              ? AppColors.white
              : AppColors.onSurface;
          expect(fg, expected, reason: '$fill on $underlay');
          expect(
            _contrast(fg, effective),
            greaterThanOrEqualTo(4.5),
            reason: '$fill on $underlay',
          );
        }
      }
    },
  );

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
          home: const Scaffold(body: GitHubAppStatusCard(workspaceId: 'ws')),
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

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('splash progress contrasts on accent ($mode)', (tester) async {
      registerFallbackValue(AuthCheckSession());
      final auth = _MockAuthBloc();
      when(() => auth.state).thenReturn(AuthInitial());
      when(() => auth.stream).thenAnswer((_) => const Stream.empty());
      when(() => auth.add(any())).thenReturn(null);

      await tester.pumpWidget(
        _themedApp(
          themeMode: mode,
          home: BlocProvider<AuthBloc>.value(
            value: auth,
            child: const SplashScreen(),
          ),
        ),
      );
      await tester.pump();

      final indicator = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      final el = tester.element(find.byType(LinearProgressIndicator));
      expect(indicator.color, AppColors.onAccentOf(el));
      expect(
        _contrast(indicator.color!, _requireAncestorBackground(el)),
        greaterThanOrEqualTo(4.5),
      );

      // Splash schedules a 3s session check — flush so the test binding is clean.
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('voice send icon contrasts on accent ($mode)', (tester) async {
      await tester.pumpWidget(
        _themedApp(
          themeMode: mode,
          home: Scaffold(
            body: VoiceRecordingBar(
              startedAt: DateTime.now(),
              onCancel: () {},
              onSend: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      final icon = tester.widget<Icon>(find.byIcon(Icons.send_rounded));
      final el = tester.element(find.byIcon(Icons.send_rounded));
      expect(icon.color, AppColors.onAccentOf(el));
      expect(
        _contrast(icon.color!, _requireAncestorBackground(el)),
        greaterThanOrEqualTo(4.5),
      );
    });

    testWidgets('upgrade-to-pro banner text contrasts on accent ($mode)', (
      tester,
    ) async {
      final auth = _MockAuthBloc();
      when(() => auth.state).thenReturn(AuthInitial());
      when(() => auth.stream).thenAnswer((_) => const Stream.empty());

      await tester.pumpWidget(
        _themedApp(
          themeMode: mode,
          home: BlocProvider<AuthBloc>.value(
            value: auth,
            child: const Scaffold(body: UpgradeToProBanner()),
          ),
        ),
      );
      await tester.pump();

      final title = find.text('Upgrade to Pro');
      expect(title, findsOneWidget);
      final el = tester.element(title);
      final text = tester.widget<Text>(title);
      expect(text.style!.color, AppColors.onAccentOf(el));
      expect(
        _contrast(text.style!.color!, _requireAncestorBackground(el)),
        greaterThanOrEqualTo(4.5),
      );
    });

    testWidgets('media upload banner muted text contrasts on card ($mode)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _themedApp(
          themeMode: mode,
          home: const Scaffold(body: MediaUploadBanner(kind: MediaKind.image)),
        ),
      );
      await tester.pump();

      final label = find.text('Uploading photo...');
      final el = tester.element(label);
      final text = tester.widget<Text>(label);
      expect(
        _contrast(text.style!.color!, _requireAncestorBackground(el)),
        greaterThanOrEqualTo(4.5),
      );
    });

    testWidgets('entity avatar initials contrast on accent ($mode)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _themedApp(
          themeMode: mode,
          home: BlocProvider(
            create: (_) =>
                ImagePickerBloc(selectPictureUseCase: _MockSelectPicture()),
            child: Scaffold(
              body: EntityAvatarUploadField(
                label: 'Icon',
                sourceSheetTitle: 'Pick',
                initialsBuilder: () => 'AB',
                initialsFallback: 'A',
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // Widget renders only the first character of initialsBuilder().
      final initial = find.text('A');
      expect(initial, findsOneWidget);
      final el = tester.element(initial);
      final text = tester.widget<Text>(initial);
      expect(text.style!.color, AppColors.onAccentOf(el));
      expect(
        _contrast(text.style!.color!, _requireAncestorBackground(el)),
        greaterThanOrEqualTo(4.5),
      );
    });

    testWidgets('paywall savings chip contrasts on accent ($mode)', (
      tester,
    ) async {
      final phone = TextEditingController();
      addTearDown(phone.dispose);
      await tester.pumpWidget(
        _themedApp(
          themeMode: mode,
          home: Scaffold(
            body: PaywallContent(
              plans: const [kTestMonthlyPlan, kTestYearlyPlan],
              selectedPlanId: 'plan_yearly',
              phase: PaywallUiPhase.ready,
              statusMessage: null,
              errorMessage: null,
              showPhoneField: false,
              phoneController: phone,
              onClose: () {},
              onRetryLoad: () {},
              onRestoreStatus: () {},
              onPlanSelected: (_) {},
              onSubscribe: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      final chip = find.textContaining('Best value');
      expect(chip, findsOneWidget);
      final el = tester.element(chip);
      final text = tester.widget<Text>(chip);
      expect(text.style!.color, AppColors.onAccentOf(el));
      expect(
        _contrast(text.style!.color!, _requireAncestorBackground(el)),
        greaterThanOrEqualTo(4.5),
      );
    });

    testWidgets('workspace initials avatar contrasts on accent ($mode)', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            githubAppInstallationProvider('ws-1').overrideWith(
              (ref) => Stream.value(
                const GitHubAppInstallationEntity(
                  status: GitHubAppInstallationStatus.notConnected,
                ),
              ),
            ),
          ],
          child: _themedApp(
            themeMode: mode,
            home: Scaffold(
              appBar: WorkspaceDetailAppBar(
                workspace: _workspace(),
                canManageWorkspace: false,
              ),
              body: const SizedBox.shrink(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // "Alpha Hub" → "AH"
      final initial = find.text('AH');
      expect(initial, findsOneWidget);
      final el = tester.element(initial);
      final text = tester.widget<Text>(initial);
      expect(text.style!.color, AppColors.onAccentOf(el));
      expect(
        _contrast(text.style!.color!, _requireAncestorBackground(el)),
        greaterThanOrEqualTo(4.5),
      );
    });

    for (final outgoing in [false, true]) {
      testWidgets('AudioMessageContent ${outgoing ? 'outgoing' : 'incoming'} '
          'play icon and waveform contrast ($mode)', (tester) async {
        late Color underlay;
        await tester.pumpWidget(
          _themedApp(
            themeMode: mode,
            home: Builder(
              builder: (context) {
                underlay = outgoing
                    ? AppColors.chatOutgoingBubble
                    : AppColors.cardOf(context);
                return Scaffold(
                  backgroundColor: AppColors.pageOf(context),
                  body: ColoredBox(
                    color: underlay,
                    child: AudioMessageContent(
                      message: ChatMessage(
                        id: outgoing ? 'out-1' : 'in-1',
                        senderName: 'Dev',
                        time: '12:00',
                        isOutgoing: outgoing,
                        type: ChatMessageType.audio,
                        audioDuration: '0:12',
                        durationMs: 12000,
                        mediaUrl: null,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pump();

        final play = find.byIcon(Icons.play_arrow_rounded);
        expect(play, findsOneWidget);
        final icon = tester.widget<Icon>(play);
        final iconEl = tester.element(play);
        expect(
          _contrast(icon.color!, _requireAncestorBackground(iconEl)),
          greaterThanOrEqualTo(4.5),
        );

        final wave = tester.widget<VoiceWaveform>(find.byType(VoiceWaveform));
        expect(
          _contrast(wave.activeColor, underlay),
          greaterThanOrEqualTo(4.5),
          reason: outgoing
              ? 'outgoing waveform on chat bubble'
              : 'incoming waveform on card',
        );
      });
    }

    testWidgets(
      'workspace overall progress card text contrasts on gradient ($mode)',
      (tester) async {
        await tester.pumpWidget(
          _themedApp(
            themeMode: mode,
            home: const Scaffold(
              body: WorkspaceOverallProgressCard(
                progress: WorkspaceTaskProgress(
                  totalCount: 4,
                  doneCount: 1,
                  inReviewCount: 1,
                  inProgressCount: 1,
                  todoCount: 1,
                  ratio: 0.375,
                  inReviewWeight: 0.5,
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        for (final label in [
          'Task progress',
          '1 of 4 tasks done',
          'Includes 50% credit for started or in-progress tasks',
        ]) {
          final finder = find.text(label);
          expect(finder, findsOneWidget, reason: label);
          final text = tester.widget<Text>(finder);
          expect(text.style!.color!.a, 1.0, reason: '$label must be opaque');
          for (final stop in [
            AppColors.overviewGradientStart,
            AppColors.overviewGradientEnd,
          ]) {
            expect(
              _contrast(text.style!.color!, stop),
              greaterThanOrEqualTo(4.5),
              reason: '$label on $stop',
            );
          }
        }
      },
    );

    testWidgets(
      'milestone overview header text contrasts on gradient ($mode)',
      (tester) async {
        registerFallbackValue(WatchAllMembersEvent('ws-1'));
        registerFallbackValue(WatchAllMilestonesEvent('ws-1'));
        final auth = _MockAuthBloc();
        final members = _MockMembersBloc();
        final milestones = _MockMilestonesBloc();
        when(() => auth.state).thenReturn(
          AuthSuccess(
            UserEntity(
              id: 'uid',
              githubId: 42,
              githubUsername: 'admin',
              displayName: 'Admin',
              avatarUrl: null,
              email: 'admin@example.com',
              subscription: null,
              createdAt: DateTime(2026),
              lastSeen: DateTime(2026),
            ),
          ),
        );
        when(() => auth.stream).thenAnswer((_) => const Stream.empty());
        when(() => members.state).thenReturn(const MembersLoaded([]));
        when(() => members.stream).thenAnswer((_) => const Stream.empty());
        when(() => members.add(any())).thenReturn(null);
        when(() => milestones.state).thenReturn(
          WatchMilestonesLoaded(
            milestones: [_milestone()],
            workspaceId: 'ws-1',
          ),
        );
        when(() => milestones.stream).thenAnswer((_) => const Stream.empty());
        when(() => milestones.add(any())).thenReturn(null);

        await tester.pumpWidget(
          _themedApp(
            themeMode: mode,
            home: MultiBlocProvider(
              providers: [
                BlocProvider<AuthBloc>.value(value: auth),
                BlocProvider<WatchMembersBloc>.value(value: members),
                BlocProvider<WatchMilestonesBloc>.value(value: milestones),
              ],
              child: MilestoneListScreen(workspace: _workspace()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Gradient body copy (skip the warning-container "OVERDUE" chip).
        for (final label in ['MVP Launch', 'Open', 'Closed', 'Overdue']) {
          final finder = find.text(label);
          expect(finder, findsWidgets, reason: label);
          final text = tester.widget<Text>(finder.first);
          expect(text.style!.color!.a, 1.0, reason: '$label must be opaque');
          for (final stop in [
            AppColors.overviewGradientStart,
            AppColors.overviewGradientEnd,
          ]) {
            expect(
              _contrast(text.style!.color!, stop),
              greaterThanOrEqualTo(4.5),
              reason: '$label on $stop',
            );
          }
        }
        // Day count follows the local calendar, so it must not be frozen at
        // the value that matched on the day this assertion was written.
        final days = _milestone().daysOverdue;
        final dueLabel = days == 1 ? 'Overdue · 1 day' : 'Overdue · $days days';
        final due = find.textContaining(dueLabel);
        expect(due, findsOneWidget);
        final dueText = tester.widget<Text>(due);
        expect(dueText.style!.color!.a, 1.0);
        for (final stop in [
          AppColors.overviewGradientStart,
          AppColors.overviewGradientEnd,
        ]) {
          expect(
            _contrast(dueText.style!.color!, stop),
            greaterThanOrEqualTo(4.5),
          );
        }
      },
    );
  }
}

import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/repository/stakeholder_repository.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/invite_stakeholders_usecase.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/reinvite_stakeholder_usecase.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/watch_stakeholders_usecase.dart';
import 'package:dev_hub/features/stakeholders/presentation/providers/stakeholders_providers.dart';
import 'package:dev_hub/features/stakeholders/presentation/widgets/invite_stakeholders_sheet.dart';
import 'package:dev_hub/features/stakeholders/presentation/widgets/workspace_stakeholders_quick_entry.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _FakeStakeholderRepository implements StakeholderRepository {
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
  }) => Stream.value(const []);
}

UserEntity _adminUser() {
  return UserEntity(
    id: 'firebase-admin',
    githubId: 42,
    githubUsername: 'admin',
    displayName: 'Admin',
    email: 'admin@example.com',
    avatarUrl: null,
    subscription: null,
    createdAt: DateTime(2026),
    lastSeen: DateTime(2026),
  );
}

WorkspaceEntity _workspace() {
  return WorkspaceEntity(
    id: 'ws-test',
    name: 'Test Workspace',
    adminId: '42',
    adminUids: const ['42'],
    orgId: '1',
    githubOrgLogin: 'org',
    repositoryName: 'repo',
  );
}

Widget _host({
  required Widget child,
  required StakeholderRepository repo,
  required AuthBloc auth,
  GoRouter? router,
  ThemeData? theme,
}) {
  final scope = ProviderScope(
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
      child: router == null
          ? MaterialApp(
              theme: theme,
              home: Scaffold(body: child),
            )
          : MaterialApp.router(theme: theme, routerConfig: router),
    ),
  );
  return scope;
}

void main() {
  late _MockAuthBloc auth;
  late _FakeStakeholderRepository repo;

  setUp(() {
    auth = _MockAuthBloc();
    repo = _FakeStakeholderRepository();
    when(() => auth.state).thenReturn(AuthSuccess(_adminUser()));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());
  });

  testWidgets(
    'workspace entry shows labeled Invite stakeholder and Stakeholder list & status actions',
    (tester) async {
      tester.view.physicalSize = const Size(390, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _host(
          auth: auth,
          repo: repo,
          child: WorkspaceStakeholdersQuickEntry(workspace: _workspace()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('stakeholder-entry-invite')), findsOneWidget);
      expect(find.text('Invite stakeholder'), findsOneWidget);
      expect(find.byIcon(Icons.person_add_alt_1_rounded), findsOneWidget);

      expect(find.byKey(const Key('stakeholder-entry-list')), findsOneWidget);
      expect(find.text('Stakeholder list & status'), findsOneWidget);
      expect(find.byIcon(Icons.people_outline_rounded), findsOneWidget);
    },
  );

  testWidgets('Invite stakeholder opens the invite sheet', (tester) async {
    await tester.pumpWidget(
      _host(
        auth: auth,
        repo: repo,
        child: WorkspaceStakeholdersQuickEntry(workspace: _workspace()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('stakeholder-entry-invite')));
    await tester.pumpAndSettle();

    expect(find.byType(InviteStakeholdersSheet), findsOneWidget);
    expect(find.text('Invite stakeholders'), findsOneWidget);
  });

  testWidgets('Stakeholder list & status navigates to the stakeholders route', (
    tester,
  ) async {
    final workspace = _workspace();
    final router = GoRouter(
      initialLocation: '/workspace-home',
      routes: [
        GoRoute(
          path: '/workspace-home',
          builder: (_, _) => Scaffold(
            body: WorkspaceStakeholdersQuickEntry(workspace: workspace),
          ),
        ),
        GoRoute(
          path: AppRoutePaths.workspaceStakeholders(workspace.id),
          builder: (_, _) =>
              const Scaffold(body: Text('stakeholders-list-screen')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      _host(
        auth: auth,
        repo: repo,
        router: router,
        child: const SizedBox.shrink(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('stakeholder-entry-list')));
    await tester.pumpAndSettle();

    expect(find.text('stakeholders-list-screen'), findsOneWidget);
    expect(find.text('Invite stakeholder'), findsNothing);
    expect(
      router.state.uri.path,
      AppRoutePaths.workspaceStakeholders(workspace.id),
    );
  });

  testWidgets(
    'quick entry card surface follows dark theme via AppColors.cardOf',
    (tester) async {
      await tester.pumpWidget(
        _host(
          auth: auth,
          repo: repo,
          theme: ThemeData.dark(useMaterial3: true),
          child: WorkspaceStakeholdersQuickEntry(workspace: _workspace()),
        ),
      );
      await tester.pumpAndSettle();

      final entryContext = tester.element(
        find.byType(WorkspaceStakeholdersQuickEntry),
      );
      final card = tester
          .widgetList<Material>(find.byType(Material))
          .firstWhere((m) => m.color == AppColors.cardOf(entryContext));
      expect(card.color, isNot(AppColors.white));
      expect(card.color, AppColors.cardOf(entryContext));
    },
  );
}

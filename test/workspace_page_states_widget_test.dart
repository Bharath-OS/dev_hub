import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_action_bloc/workspace_action_bloc.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/workspace.dart';
import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/workspace_presentation_providers.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockWorkspaceBloc extends Mock implements WorkspaceBloc {}

class _MockWorkspaceActionBloc extends Mock implements WorkspaceActionBloc {}

UserEntity _adminUser() => UserEntity(
  id: 'firebase-1',
  githubId: 42,
  githubUsername: 'owner',
  displayName: 'Owner',
  avatarUrl: '',
  email: 'owner@example.com',
  subscription: null,
  createdAt: DateTime(2026),
  lastSeen: DateTime(2026),
  currentOrganizationId: '1',
  currentOrganizationLogin: 'acme',
  currentRole: 'admin',
);

Widget _wrap({
  required AuthBloc auth,
  required WorkspaceBloc workspace,
  required WorkspaceActionBloc actions,
  required Widget child,
}) {
  return MultiBlocProvider(
    providers: [
      BlocProvider<AuthBloc>.value(value: auth),
      BlocProvider<WorkspaceBloc>.value(value: workspace),
      BlocProvider<WorkspaceActionBloc>.value(value: actions),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  late _MockAuthBloc auth;
  late _MockWorkspaceBloc workspace;
  late _MockWorkspaceActionBloc actions;

  setUp(() {
    auth = _MockAuthBloc();
    workspace = _MockWorkspaceBloc();
    actions = _MockWorkspaceActionBloc();
    when(() => actions.state).thenReturn(WorkspaceActionInitial());
    when(() => actions.stream).thenAnswer((_) => const Stream.empty());
  });

  Future<void> pumpAtSize(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      workspacePresentationScope(
        billingUid: 'firebase-1',
        child: _wrap(
          auth: auth,
          workspace: workspace,
          actions: actions,
          child: const WorkspacePage(),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('shows loading then empty state at 360px', (tester) async {
    final workspaceEvents = StreamController<WorkspaceState>.broadcast();
    when(() => auth.state).thenReturn(AuthOrgAdminSuccess(_adminUser()));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());
    when(() => workspace.state).thenReturn(WorkspaceLoadingState());
    when(() => workspace.stream).thenAnswer((_) => workspaceEvents.stream);
    addTearDown(workspaceEvents.close);

    await pumpAtSize(tester, const Size(360, 800));
    expect(find.text('Loading workspaces…'), findsOneWidget);

    when(() => workspace.state).thenReturn(const WorkspaceLoaded([]));
    workspaceEvents.add(const WorkspaceLoaded([]));
    await tester.pump();
    expect(find.text('Create your first workspace'), findsOneWidget);
  });

  testWidgets('shows error with retry', (tester) async {
    when(() => auth.state).thenReturn(AuthOrgAdminSuccess(_adminUser()));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());
    when(
      () => workspace.state,
    ).thenReturn(const WorkspaceFailure('permission-denied'));
    when(() => workspace.stream).thenAnswer(
      (_) => Stream<WorkspaceState>.value(
        const WorkspaceFailure('permission-denied'),
      ),
    );

    await pumpAtSize(tester, const Size(390, 800));
    expect(find.text('Couldn’t load workspaces'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('uses multi-column grid at 1280px width', (tester) async {
    when(() => auth.state).thenReturn(AuthOrgAdminSuccess(_adminUser()));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());
    final workspaces = List.generate(
      3,
      (i) => WorkspaceEntity(
        id: 'ws-$i',
        name: 'Workspace $i',
        orgId: '1',
        githubOrgLogin: 'acme',
        repositoryName: 'acme/app',
        adminId: '42',
      ),
    );
    when(() => workspace.state).thenReturn(WorkspaceLoaded(workspaces));
    when(() => workspace.stream).thenAnswer(
      (_) => Stream<WorkspaceState>.value(WorkspaceLoaded(workspaces)),
    );

    await pumpAtSize(tester, const Size(1280, 900));
    await tester.pumpAndSettle();
    expect(find.text('Workspace 0'), findsOneWidget);
    expect(find.text('Workspace 1'), findsOneWidget);
    expect(find.text('Workspace 2'), findsOneWidget);
    expect(find.byType(GridView), findsOneWidget);
  });
}

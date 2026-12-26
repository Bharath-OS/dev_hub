import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_action_bloc/workspace_action_bloc.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_quick_actions_grid.dart';
import 'package:dev_hub/features/workspace/presentation/workspace.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/workspace_presentation_providers.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockWorkspaceBloc extends Mock implements WorkspaceBloc {}

class _MockWorkspaceActionBloc extends Mock implements WorkspaceActionBloc {}

WorkspaceEntity _workspace() => WorkspaceEntity(
  id: 'ws-1',
  name: 'Alpha Hub',
  orgId: '1',
  githubOrgLogin: 'acme',
  repositoryName: 'acme/app',
  adminId: '42',
  numberOfTeams: 1,
);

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

void main() {
  testWidgets('quick actions grid uses theme border in dark mode', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: Scaffold(
          body: SingleChildScrollView(
            child: WorkspaceQuickActionsGrid(workspace: _workspace()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Teams'), findsOneWidget);
    expect(find.text('Milestones'), findsOneWidget);

    final material = tester.widget<Material>(
      find
          .descendant(
            of: find.byType(WorkspaceQuickActionsGrid),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(material.color, isNot(AppColors.surfaceContainerLowest));

    final borderColor = ThemeData.dark(
      useMaterial3: true,
    ).colorScheme.outlineVariant;
    final decorated = tester
        .widgetList<Container>(
          find.descendant(
            of: find.byType(WorkspaceQuickActionsGrid),
            matching: find.byType(Container),
          ),
        )
        .where((c) => c.decoration is BoxDecoration)
        .map((c) => c.decoration! as BoxDecoration)
        .where((d) => d.border != null)
        .toList();
    expect(decorated, isNotEmpty);
    expect(
      decorated.any((d) => (d.border as Border).top.color == borderColor),
      isTrue,
    );
  });

  testWidgets('workspace list cards use theme border in dark mode', (
    tester,
  ) async {
    final auth = _MockAuthBloc();
    final workspace = _MockWorkspaceBloc();
    final actions = _MockWorkspaceActionBloc();

    when(() => auth.state).thenReturn(AuthOrgAdminSuccess(_adminUser()));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());
    when(() => workspace.state).thenReturn(
      WorkspaceLoaded([_workspace()]),
    );
    when(() => workspace.stream).thenAnswer((_) => const Stream.empty());
    when(() => actions.state).thenReturn(WorkspaceActionInitial());
    when(() => actions.stream).thenAnswer((_) => const Stream.empty());

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      workspacePresentationScope(
        billingUid: 'firebase-1',
        child: MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>.value(value: auth),
            BlocProvider<WorkspaceBloc>.value(value: workspace),
            BlocProvider<WorkspaceActionBloc>.value(value: actions),
          ],
          child: MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: const WorkspacePage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Alpha Hub'), findsOneWidget);

    final borderColor = ThemeData.dark(
      useMaterial3: true,
    ).colorScheme.outlineVariant;
    final boxes = tester
        .widgetList<Container>(find.byType(Container))
        .where((c) => c.decoration is BoxDecoration)
        .map((c) => c.decoration! as BoxDecoration)
        .where((d) => d.border is Border)
        .toList();
    expect(boxes, isNotEmpty);
    expect(
      boxes.any((d) {
        final border = d.border! as Border;
        return border.left.color == borderColor ||
            border.top.color == borderColor;
      }),
      isTrue,
      reason: 'workspace list should use outlineVariant borders in dark mode',
    );
  });
}

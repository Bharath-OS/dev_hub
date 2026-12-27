import 'dart:async';

import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_action_bloc/workspace_action_bloc.dart'
    hide WorkspaceDisplayState;
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/workspace.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/workspace_presentation_providers.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockWorkspaceBloc extends Mock implements WorkspaceBloc {}

class _MockWorkspaceActionBloc extends Mock implements WorkspaceActionBloc {}

UserEntity _memberUser() => UserEntity(
  id: 'firebase-1',
  githubId: 99,
  githubUsername: 'member',
  displayName: 'Member',
  avatarUrl: '',
  email: 'member@example.com',
  subscription: null,
  createdAt: DateTime(2026),
  lastSeen: DateTime(2026),
  currentOrganizationId: '1',
  currentOrganizationLogin: 'acme',
  currentRole: 'member',
);

void main() {
  setUpAll(() {
    registerFallbackValue(
      const LeaveFromTheWorkspaceEvent(
        userId: '0',
        userRole: 'member',
        workspaceId: 'ws',
        repoName: 'org/repo',
        gitHubUsername: 'u',
      ),
    );
    registerFallbackValue(const WatchWorkspacesEvent('0'));
  });

  testWidgets(
    'leave failure from workspace list card shows error snackbar',
    (tester) async {
      final auth = _MockAuthBloc();
      final workspace = _MockWorkspaceBloc();
      final actions = _MockWorkspaceActionBloc();
      final actionEvents = StreamController<WorkspaceActionState>.broadcast();
      addTearDown(actionEvents.close);

      final workspaces = [
        WorkspaceEntity(
          id: 'ws-1',
          name: 'Alpha',
          orgId: '1',
          githubOrgLogin: 'acme',
          repositoryName: 'acme/app',
          adminId: '1',
        ),
      ];

      when(() => auth.state).thenReturn(AuthOrgMember(_memberUser()));
      when(() => auth.stream).thenAnswer((_) => const Stream.empty());
      when(() => workspace.state).thenReturn(WorkspaceLoaded(workspaces));
      when(() => workspace.stream).thenAnswer(
        (_) => Stream<WorkspaceState>.value(WorkspaceLoaded(workspaces)),
      );
      when(() => actions.state).thenReturn(WorkspaceActionInitial());
      when(() => actions.stream).thenAnswer((_) => actionEvents.stream);
      when(() => actions.add(any())).thenReturn(null);
      when(() => workspace.add(any())).thenReturn(null);

      tester.view.physicalSize = const Size(390, 800);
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
            child: const MaterialApp(home: WorkspacePage()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Alpha'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leave workspace'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yes'));
      await tester.pumpAndSettle();

      verify(
        () => actions.add(any(that: isA<LeaveFromTheWorkspaceEvent>())),
      ).called(1);

      when(() => actions.state).thenReturn(
        WorkspaceActionFailure(PermissionFailure().message),
      );
      actionEvents.add(WorkspaceActionFailure(PermissionFailure().message));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text(PermissionFailure().message), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
    },
  );
}

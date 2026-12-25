import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/workspace/bloc/repository_bloc.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_action_bloc/workspace_action_bloc.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_management_bottom_sheet.dart';
import 'package:dev_hub/shared/domain/usecase/select_profile_picture_use_case.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockRepositoryBloc extends Mock implements RepositoryBloc {}

class _MockWorkspaceActionBloc extends Mock implements WorkspaceActionBloc {}

class _MockSelectPicture extends Mock implements SelectProfilePictureUseCase {}

void main() {
  testWidgets('repository list failure shows the GitHub App message', (
    tester,
  ) async {
    final auth = _MockAuthBloc();
    final repos = _MockRepositoryBloc();
    final actions = _MockWorkspaceActionBloc();
    final user = UserEntity(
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
    when(() => auth.state).thenReturn(AuthSuccess(user));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());
    when(() => repos.state).thenReturn(
      const RepositoriesFailure(
        'Install the Dev Hub GitHub App on this organization, then refresh the repository list.',
      ),
    );
    when(() => repos.stream).thenAnswer((_) => const Stream.empty());
    when(() => actions.state).thenReturn(WorkspaceActionInitial());
    when(() => actions.stream).thenAnswer((_) => const Stream.empty());

    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: auth),
              BlocProvider<RepositoryBloc>.value(value: repos),
              BlocProvider<WorkspaceActionBloc>.value(value: actions),
            ],
            child: RepositoryProvider<SelectProfilePictureUseCase>.value(
              value: _MockSelectPicture(),
              child: const Scaffold(
                body: WorkspaceManagementBottomSheet(
                  title: 'New workspace',
                  description: 'Create',
                  isEditing: false,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.textContaining('GitHub App'), findsOneWidget);
  });
}

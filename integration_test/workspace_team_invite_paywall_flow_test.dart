import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/subscription/data/repository/subscription_plans_repository.dart';
import 'package:dev_hub/features/subscription/domain/razorpay_catalog_plan.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';
import 'package:dev_hub/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:dev_hub/features/subscription/presentation/workspace_creation_guard.dart';
import 'package:dev_hub/features/teams_management/presentation/widgets/team_management_bottom_sheet.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_quick_actions_grid.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_management_bottom_sheet.dart';
import 'package:dev_hub/shared/domain/usecase/select_profile_picture_use_case.dart';
import 'package:dev_hub/shared/presentation/bloc/picture_bloc/image_picker_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../test/helpers/firebase_test_bootstrap.dart';
import 'helpers/test_fixtures.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockWorkspaceBloc extends Mock implements WorkspaceBloc {}

class _FakePlansRepository extends SubscriptionPlansRepository {
  @override
  Future<Either<String, List<RazorpayCatalogPlan>>> fetchPlans() async {
    return right(const []);
  }
}

class _MockSelectPicture extends Mock implements SelectProfilePictureUseCase {}

UserEntity _admin() => UserEntity(
  id: 'admin-1',
  githubId: 1,
  githubUsername: 'dev',
  displayName: 'Dev',
  avatarUrl: '',
  email: 'dev@example.com',
  subscription: null,
  createdAt: DateTime.utc(2026),
  lastSeen: DateTime.utc(2026),
  currentOrganizationId: 'org-1',
  currentOrganizationLogin: 'acme',
  currentRole: 'admin',
);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ensureFirebaseForTests);

  testWidgets(
    'hub quick actions reach team create and invite; paywall on 4th workspace',
    (tester) async {
      final workspace = IntegrationFixtures.workspace();
      final auth = _MockAuthBloc();
      when(() => auth.state).thenReturn(AuthOrgAdminSuccess(_admin()));
      when(() => auth.stream).thenAnswer((_) => const Stream.empty());

      await tester.pumpWidget(
        MaterialApp(
          home: RepositoryProvider<SelectProfilePictureUseCase>(
            create: (_) => _MockSelectPicture(),
            child: Scaffold(
              body: WorkspaceQuickActionsGrid(workspace: workspace),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Create Team'));
      await tester.pumpAndSettle();
      expect(find.byType(TeamManagementBottomSheet), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Invite Member'));
      await tester.pumpAndSettle();
      expect(find.text('Send Invite'), findsOneWidget);

      final wsBloc = _MockWorkspaceBloc();
      final owned = List.generate(
        3,
        (i) => WorkspaceEntity(
          id: 'w$i',
          name: 'W$i',
          orgId: '1',
          githubOrgLogin: 'acme',
          repositoryName: 'acme/a',
          adminId: '1',
          adminUids: const ['1'],
        ),
      );
      when(() => wsBloc.state).thenReturn(WorkspaceLoaded(owned));
      when(() => wsBloc.stream).thenAnswer((_) => const Stream.empty());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userBillingSnapshotProvider('admin-1').overrideWith(
              (ref) => Stream.value(
                UserBillingSnapshot.free(workspacesCreatedCount: 3),
              ),
            ),
            subscriptionPlansRepositoryProvider.overrideWithValue(
              _FakePlansRepository(),
            ),
          ],
          child: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: auth),
              BlocProvider<WorkspaceBloc>.value(value: wsBloc),
            ],
            child: MaterialApp(
              home: Consumer(
                builder: (context, ref, _) => Scaffold(
                  body: FilledButton(
                    onPressed: () => ensureCanCreateWorkspace(context, ref),
                    child: const Text('Create workspace'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Create workspace'));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.text('Upgrade to Pro'), findsOneWidget);
    },
  );

  testWidgets('create workspace sheet is reachable with title', (tester) async {
    final select = _MockSelectPicture();
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => ImagePickerBloc(selectPictureUseCase: select),
          child: const Scaffold(
            body: WorkspaceManagementBottomSheet(
              title: 'Create Workspace',
              description: 'Set up your workspace.',
              isEditing: false,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Create Workspace'), findsWidgets);
  });
}

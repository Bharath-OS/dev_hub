import 'dart:async';

import 'package:dev_hub/core/errors/failures.dart' hide AuthFailure, ProfileFailure;
import 'package:dev_hub/core/utils/with_write_timeout.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/membership/bloc/membership_bloc.dart';
import 'package:dev_hub/features/membership/presentation/member%20invitation/pages/invite_member_sheet.dart';
import 'package:dev_hub/features/milestone/data/models/milestone_model.dart';
import 'package:dev_hub/features/milestone/domain/repository/milestone_repository.dart';
import 'package:dev_hub/features/milestone/domain/usecases/milestone_usecases.dart';
import 'package:dev_hub/features/milestone/params/milestone_params.dart';
import 'package:dev_hub/features/milestone/presentation/create_edit_milestone_sheet.dart';
import 'package:dev_hub/features/milestone/providers/milestones_provider.dart';
import 'package:dev_hub/features/profile/bloc/profile_bloc.dart';
import 'package:dev_hub/features/profile/presentation/widgets/edit_username_bottom_sheet_content.dart';
import 'package:dev_hub/features/stakeholders/data/datasource/stakeholder_invite_delivery_datasource.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_invite_delivery.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';
import 'package:dev_hub/features/stakeholders/domain/repository/stakeholder_repository.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/invite_stakeholders_usecase.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/reinvite_stakeholder_usecase.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/watch_stakeholders_usecase.dart';
import 'package:dev_hub/features/stakeholders/presentation/pages/workspace_stakeholders_screen.dart';
import 'package:dev_hub/features/stakeholders/presentation/providers/stakeholders_providers.dart';
import 'package:dev_hub/features/teams_management/bloc/teams_bloc.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:dev_hub/features/teams_management/presentation/widgets/team_management_bottom_sheet.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/shared/domain/usecase/select_profile_picture_use_case.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockProfileBloc extends Mock implements ProfileBloc {}

class _MockMembershipBloc extends Mock implements MembershipBloc {}

class _MockTeamsBloc extends Mock implements TeamsBloc {}

class _MockSelectPicture extends Mock implements SelectProfilePictureUseCase {}

class _FailingMilestoneRepo implements MilestoneRepository {
  @override
  Future<Either<Failure, MilestoneModel>> createMilestone(
    CreateMilestoneParams params,
  ) async => left(NetworkFailure());

  @override
  Future<Either<Failure, MilestoneModel>> updateMilestone(
    UpdateMilestoneParams params,
  ) async => left(NetworkFailure());

  @override
  Future<Either<Failure, void>> deleteMilestone(
    DeleteMilestoneParams params,
  ) async => left(NetworkFailure());

  @override
  Future<Either<Failure, MilestoneModel>> getMilestone(
    GetMilestoneParams params,
  ) async => throw UnimplementedError();

  @override
  Future<Either<Failure, List<MilestoneModel>>> getMilestones(
    GetMilestonesParams params,
  ) async => right(const []);

  @override
  Future<Either<Failure, Stream<List<MilestoneModel>>>> watchMilestones(
    GetMilestonesParams params,
  ) async => right(const Stream.empty());

  @override
  Future<Either<Failure, MilestoneModel>> adjustMilestoneCounts(
    AdjustMilestoneCountsParams params,
  ) async => throw UnimplementedError();
}

class _FakeStakeholderRepo implements StakeholderRepository {
  _FakeStakeholderRepo(this._stream);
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

class _FakeDeliveryDatasource implements StakeholderInviteDeliveryDatasource {
  _FakeDeliveryDatasource(this._stream);
  final Stream<List<StakeholderInviteDelivery>> _stream;

  @override
  Stream<List<StakeholderInviteDelivery>> watchDeliveries({
    required String workspaceId,
  }) => _stream;
}

UserEntity _admin() => UserEntity(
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

WorkspaceEntity _workspace() => WorkspaceEntity(
  id: 'ws-test',
  name: 'Test Workspace',
  adminId: '42',
  adminUids: const ['42'],
  orgId: '1',
  githubOrgLogin: 'org',
  repositoryName: 'repo',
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

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(const EditUsernameEvent('fallback'));
  });

  testWidgets('offline write timeout surfaces OfflineSyncFailure', (
    tester,
  ) async {
    Object? caught;
    try {
      await withWriteTimeout(
        () => Future<void>.delayed(const Duration(seconds: 5)),
        timeout: const Duration(milliseconds: 30),
      );
    } catch (e) {
      caught = e;
    }
    expect(caught, isA<OfflineSyncFailure>());
  });

  testWidgets('milestone create failure on real sheet', (tester) async {
    final repo = _FailingMilestoneRepo();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          createMilestoneUseCaseProvider.overrideWithValue(
            CreateMilestoneUseCase(repo),
          ),
          updateMilestoneUseCaseProvider.overrideWithValue(
            UpdateMilestoneUseCase(repo),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return TextButton(
                  onPressed: () {
                    CustomBottomSheet.show(
                      context: context,
                      child: const CreateEditMilestoneSheet(
                        workspaceId: 'ws-1',
                        owner: 'acme',
                        repo: 'app',
                        createdBy: 'uid',
                      ),
                    );
                  },
                  child: const Text('open-milestone'),
                );
              },
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open-milestone'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Ship');
    await tester.pump();
    await tester.tap(find.text('Create milestone'));
    await tester.pumpAndSettle();

    expect(find.byType(CreateEditMilestoneSheet), findsOneWidget);
    expect(find.textContaining('offline'), findsOneWidget);
  });

  testWidgets('team create failure on real sheet', (tester) async {
    final teams = _MockTeamsBloc();
    final auth = _MockAuthBloc();
    final selectPicture = _MockSelectPicture();
    final stream = StreamController<TeamsState>.broadcast();
    addTearDown(stream.close);
    when(() => teams.state).thenReturn(TeamsInitial());
    when(() => teams.stream).thenAnswer((_) => stream.stream);
    when(() => auth.state).thenReturn(AuthSuccess(_admin()));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<TeamsBloc>.value(value: teams),
          BlocProvider<AuthBloc>.value(value: auth),
          RepositoryProvider<SelectProfilePictureUseCase>.value(
            value: selectPicture,
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return TextButton(
                  onPressed: () {
                    CustomBottomSheet.show(
                      context: context,
                      child: const TeamManagementBottomSheet(
                        title: 'Create Team',
                        description: 'Add a team',
                        orgName: 'acme',
                        workspaceId: 'ws-1',
                        repoFullName: 'acme/app',
                        isEditing: false,
                        currentTeamCount: 0,
                      ),
                    );
                  },
                  child: const Text('open-team'),
                );
              },
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open-team'));
    await tester.pumpAndSettle();
    expect(find.byType(TeamManagementBottomSheet), findsOneWidget);

    const failure = TeamFailure('Exception: weird firestore dump xyz');
    when(() => teams.state).thenReturn(failure);
    stream.add(failure);
    await tester.pumpAndSettle();

    expect(find.textContaining('Could not save team'), findsOneWidget);
    expect(find.textContaining('weird firestore'), findsNothing);
  });

  testWidgets('invite member failure on real sheet', (tester) async {
    final auth = _MockAuthBloc();
    final profile = _MockProfileBloc();
    final membership = _MockMembershipBloc();
    final stream = StreamController<MembershipState>.broadcast();
    addTearDown(stream.close);
    when(() => auth.state).thenReturn(AuthSuccess(_admin()));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());
    when(() => profile.state).thenReturn(ProfileInitial());
    when(() => profile.stream).thenAnswer((_) => const Stream.empty());
    when(() => membership.state).thenReturn(MembershipInitial());
    when(() => membership.stream).thenAnswer((_) => stream.stream);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: auth),
          BlocProvider<ProfileBloc>.value(value: profile),
          BlocProvider<MembershipBloc>.value(value: membership),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return TextButton(
                  onPressed: () {
                    CustomBottomSheet.show(
                      context: context,
                      child: InviteMemberSheet(
                        workspace: _workspace(),
                        team: _team(),
                      ),
                    );
                  },
                  child: const Text('open-invite'),
                );
              },
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open-invite'));
    await tester.pumpAndSettle();
    expect(find.byType(InviteMemberSheet), findsOneWidget);

    const failure = InviteFailureState('Exception: raw invite dump');
    when(() => membership.state).thenReturn(failure);
    stream.add(failure);
    await tester.pumpAndSettle();

    expect(find.textContaining('Could not invite members'), findsOneWidget);
    expect(find.textContaining('raw invite'), findsNothing);
  });

  testWidgets('profile display-name failure on real sheet', (tester) async {
    final profile = _MockProfileBloc();
    final stream = StreamController<ProfileState>.broadcast();
    addTearDown(stream.close);
    when(() => profile.state).thenReturn(ProfileInitial());
    when(() => profile.stream).thenAnswer((_) => stream.stream);
    when(() => profile.add(any())).thenAnswer((_) {
      stream.add(
        const ProfileFailure(
          'Exception: [cloud_firestore/unknown] Mysterious',
        ),
      );
    });

    await tester.pumpWidget(
      BlocProvider<ProfileBloc>.value(
        value: profile,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return TextButton(
                  onPressed: () {
                    CustomBottomSheet.show(
                      context: context,
                      child: const EditUsernameBottomSheetContent(
                        currentUsername: 'Admin',
                      ),
                    );
                  },
                  child: const Text('open-profile'),
                );
              },
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open-profile'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'New Name');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.byType(EditUsernameBottomSheetContent), findsOneWidget);
    expect(
      find.textContaining('Could not update display name'),
      findsOneWidget,
    );
    expect(find.textContaining('Mysterious'), findsNothing);
  });

  testWidgets('invite delivery failed shows snackbar and Resend', (
    tester,
  ) async {
    final auth = _MockAuthBloc();
    when(() => auth.state).thenReturn(AuthSuccess(_admin()));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());

    final repo = _FakeStakeholderRepo(
      Stream.value([
        StakeholderEntity(
          id: 'stk-mail',
          email: 'pending@example.com',
          status: StakeholderStatus.pending,
          inviteToken: 'tok',
          workspaceName: 'Test',
          invitedBy: 'uid',
          invitedAt: DateTime.now().subtract(const Duration(minutes: 1)),
          lastNotifiedAt: DateTime.now().subtract(const Duration(minutes: 1)),
        ),
      ]),
    );

    final deliveries = StreamController<List<StakeholderInviteDelivery>>();
    addTearDown(deliveries.close);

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
          stakeholderInviteDeliveryDatasourceProvider.overrideWithValue(
            _FakeDeliveryDatasource(deliveries.stream),
          ),
        ],
        child: BlocProvider<AuthBloc>.value(
          value: auth,
          child: MaterialApp(
            home: WorkspaceStakeholdersScreen(workspace: _workspace()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    deliveries.add([
      StakeholderInviteDelivery(
        stakeholderId: 'stk-mail',
        status: StakeholderInviteDeliveryStatus.failed,
        reason: 'Email authentication failed',
        updatedAt: DateTime.utc(2026, 6, 1),
      ),
    ]);
    await tester.pumpAndSettle();

    expect(find.text('Failed'), findsWidgets);
    expect(find.text('Resend'), findsOneWidget);
    expect(find.textContaining('Invite email failed'), findsOneWidget);
  });
}

import 'dart:async';

import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/membership/bloc/membership_bloc.dart';
import 'package:dev_hub/features/membership/domain/entity/invtee_invite_result.dart';
import 'package:dev_hub/features/membership/presentation/member%20invitation/pages/invite_member_sheet.dart';
import 'package:dev_hub/features/milestone/data/models/milestone_model.dart';
import 'package:dev_hub/features/milestone/domain/repository/milestone_repository.dart';
import 'package:dev_hub/features/milestone/domain/usecases/milestone_usecases.dart';
import 'package:dev_hub/features/milestone/params/milestone_params.dart';
import 'package:dev_hub/features/milestone/presentation/create_edit_milestone_sheet.dart';
import 'package:dev_hub/features/milestone/providers/milestones_provider.dart';
import 'package:dev_hub/features/profile/bloc/profile_bloc.dart';
import 'package:dev_hub/features/profile/presentation/widgets/edit_username_bottom_sheet_content.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_announcement_entity.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/domain/repository/workspace_announcement_repository.dart';
import 'package:dev_hub/features/workspace/domain/usecases/workspace_announcement_usecases.dart';
import 'package:dev_hub/features/workspace/presentation/providers/workspace_hub_providers.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_hub/create_announcement_sheet.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockProfileBloc extends Mock implements ProfileBloc {}

class _MockMembershipBloc extends Mock implements MembershipBloc {}

class _FakeMilestoneRepo implements MilestoneRepository {
  @override
  Future<Either<Failure, MilestoneModel>> createMilestone(
    CreateMilestoneParams params,
  ) async {
    return right(
      MilestoneModel(
        id: 'm1',
        workspaceId: params.workspaceId,
        title: params.title,
        description: params.description,
        dueDate: params.dueDate,
        state: 'open',
        openIssueCount: 0,
        closedIssueCount: 0,
        owner: params.owner,
        repo: params.repo,
        createdBy: params.createdBy,
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      ),
    );
  }

  @override
  Future<Either<Failure, MilestoneModel>> updateMilestone(
    UpdateMilestoneParams params,
  ) async => throw UnimplementedError();

  @override
  Future<Either<Failure, void>> deleteMilestone(
    DeleteMilestoneParams params,
  ) async => throw UnimplementedError();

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

class _FakeAnnouncementRepo implements WorkspaceAnnouncementRepository {
  @override
  Future<void> createAnnouncement({
    required String workspaceId,
    required WorkspaceAnnouncementEntity announcement,
  }) async {}

  @override
  Stream<List<WorkspaceAnnouncementEntity>> watchAnnouncements({
    required String workspaceId,
  }) => const Stream.empty();
}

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

UserEntity _user() => UserEntity(
  id: 'uid',
  githubId: 1,
  githubUsername: 'sam',
  displayName: 'Sam',
  email: 'sam@example.com',
  avatarUrl: null,
  subscription: null,
  createdAt: DateTime(2026),
  lastSeen: DateTime(2026),
);

void main() {
  setUpAll(() {
    registerFallbackValue(const EditUsernameEvent('fallback'));
  });

  testWidgets(
    'milestone create success snackbar survives CreateEditMilestoneSheet close',
    (tester) async {
      final repo = _FakeMilestoneRepo();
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
                    child: const Text('open-milestone-sheet'),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open-milestone-sheet'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Ship v1');
      await tester.pump();
      await tester.tap(find.text('Create milestone'));
      await tester.pumpAndSettle();

      expect(find.byType(CreateEditMilestoneSheet), findsNothing);
      expect(find.text('Milestone created'), findsOneWidget);
    },
  );

  testWidgets(
    'announcement success snackbar survives CreateAnnouncementSheet close',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            createWorkspaceAnnouncementUseCaseProvider.overrideWithValue(
              CreateWorkspaceAnnouncementUseCase(_FakeAnnouncementRepo()),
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
                        child: const CreateAnnouncementSheet(
                          workspaceId: 'ws-1',
                          authorUid: 'uid',
                          authorName: 'Sam',
                        ),
                      );
                    },
                    child: const Text('open-announcement-sheet'),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open-announcement-sheet'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'Hello');
      await tester.enterText(fields.at(1), 'World body');
      await tester.pump();
      await tester.tap(find.text('Post announcement'));
      await tester.pumpAndSettle();

      expect(find.byType(CreateAnnouncementSheet), findsNothing);
      expect(find.text('Announcement posted'), findsOneWidget);
    },
  );

  testWidgets(
    'display name success snackbar survives EditUsername sheet close',
    (tester) async {
      final profile = _MockProfileBloc();
      when(() => profile.state).thenReturn(ProfileInitial());
      final controller = StreamController<ProfileState>.broadcast();
      addTearDown(controller.close);
      when(() => profile.stream).thenAnswer((_) => controller.stream);
      when(() => profile.add(any())).thenAnswer((invocation) {
        final event = invocation.positionalArguments.first as ProfileEvent;
        if (event is EditUsernameEvent) {
          controller.add(UsernameUpdated(_user(), event.newUsername));
        }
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
                          currentUsername: 'Sam',
                        ),
                      );
                    },
                    child: const Text('open-username-sheet'),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open-username-sheet'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Display Name'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), 'Samantha');
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.byType(EditUsernameBottomSheetContent), findsNothing);
      expect(find.text('Display name updated'), findsOneWidget);
    },
  );

  testWidgets(
    'invite member success snackbar survives InviteMemberSheet close',
    (tester) async {
      final auth = _MockAuthBloc();
      final profile = _MockProfileBloc();
      final membership = _MockMembershipBloc();
      when(() => auth.state).thenReturn(AuthSuccess(_user()));
      when(() => auth.stream).thenAnswer((_) => const Stream.empty());
      when(() => profile.state).thenReturn(ProfileInitial());
      when(() => profile.stream).thenAnswer((_) => const Stream.empty());
      final membershipStream = StreamController<MembershipState>.broadcast();
      addTearDown(membershipStream.close);
      when(() => membership.state).thenReturn(MembershipInitial());
      when(() => membership.stream).thenAnswer((_) => membershipStream.stream);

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
                          workspace: WorkspaceEntity(
                            id: 'ws',
                            name: 'Hub',
                            orgId: '1',
                            githubOrgLogin: 'acme',
                            repositoryName: 'acme/app',
                            adminId: '42',
                          ),
                          team: _team(),
                        ),
                      );
                    },
                    child: const Text('open-invite-sheet'),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open-invite-sheet'));
      await tester.pumpAndSettle();

      const success = InviteMemberSuccess(
        successCount: 1,
        failureCount: 0,
        results: <InviteeInviteResult>[],
      );
      when(() => membership.state).thenReturn(success);
      membershipStream.add(success);
      await tester.pumpAndSettle();

      expect(find.byType(InviteMemberSheet), findsNothing);
      expect(find.textContaining('Added 1 member'), findsOneWidget);
    },
  );
}

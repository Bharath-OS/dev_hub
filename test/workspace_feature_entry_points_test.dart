import 'package:dev_hub/core/constants/repo_roles.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/presentation/providers/github_app_providers.dart';
import 'package:dev_hub/features/membership/bloc/membership_bloc.dart';
import 'package:dev_hub/features/membership/bloc/watch_members_bloc/watch_members_bloc.dart';
import 'package:dev_hub/features/membership/bloc/watch_team_members_bloc/watch_team_members_bloc.dart';
import 'package:dev_hub/features/membership/data/model/member_model.dart';
import 'package:dev_hub/features/membership/presentation/member%20invitation/pages/invite_member_sheet.dart';
import 'package:dev_hub/features/milestone/bloc/watch_milestones_bloc/watch_milestones_bloc.dart';
import 'package:dev_hub/features/profile/bloc/profile_bloc.dart';
import 'package:dev_hub/features/teams_management/bloc/teams_bloc.dart';
import 'package:dev_hub/features/teams_management/bloc/watch_teams_bloc/watch_team_bloc.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:dev_hub/features/teams_management/presentation/pages/team_info_screen.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_action_bloc/workspace_action_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_card.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_detail_app_bar.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_quick_actions_grid.dart';
import 'package:dev_hub/features/workspace/presentation/workspace_info_screen.dart';
import 'package:dev_hub/shared/domain/usecase/select_profile_picture_use_case.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockProfileBloc extends Mock implements ProfileBloc {}

class _MockMembershipBloc extends Mock implements MembershipBloc {}

class _MockWatchMembersBloc extends Mock implements WatchMembersBloc {}

class _MockWatchTeamMembersBloc extends Mock implements WatchTeamMembersBloc {}

class _MockWatchMilestonesBloc extends Mock implements WatchMilestonesBloc {}

class _MockWorkspaceActionBloc extends Mock implements WorkspaceActionBloc {}

class _MockWatchTeamBloc extends Mock implements WatchTeamBloc {}

class _MockTeamsBloc extends Mock implements TeamsBloc {}

class _MockSelectPicture extends Mock implements SelectProfilePictureUseCase {}

WorkspaceEntity _workspace({String adminId = '42'}) => WorkspaceEntity(
  id: 'ws-1',
  name: 'Alpha Hub',
  orgId: '1',
  githubOrgLogin: 'acme',
  repositoryName: 'acme/app',
  adminId: adminId,
  adminUids: [adminId],
  memberUids: [adminId, '99'],
);

UserEntity _user({int githubId = 42, String role = 'admin'}) => UserEntity(
  id: 'firebase-1',
  githubId: githubId,
  githubUsername: 'owner',
  displayName: 'Owner',
  avatarUrl: '',
  email: 'owner@example.com',
  subscription: null,
  createdAt: DateTime(2026),
  lastSeen: DateTime(2026),
  currentRole: role,
);

TeamModel _team() => TeamModel(
  id: 11,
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
  membersIds: const ['42', '99'],
  teamLeadIds: const ['42'],
  privacy: 'closed',
  permission: 'push',
  memberCount: 2,
  repoCount: 1,
);

MemberModel _member({
  required String uid,
  required String username,
  String role = 'Developer',
}) => MemberModel(
  uid: uid,
  workspaceId: 'ws-1',
  githubUsername: username,
  memberName: username,
  memberAvatarUrl: '',
  memberEmail: '$username@example.com',
  role: role,
  invitedBy: null,
  joinedAt: DateTime.utc(2026),
  teamIds: const ['11'],
  teamRoles: {'11': role},
);

void main() {
  testWidgets('hub quick actions expose Teams, Invite, Members with icons', (
    tester,
  ) async {
    var openedMembers = false;
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: WorkspaceQuickActionsGrid(
              workspace: _workspace(),
              onCreateTeam: () {},
              onOpenMembers: () => openedMembers = true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Teams'), findsOneWidget);
    expect(find.text('Invite'), findsOneWidget);
    expect(find.text('Members'), findsOneWidget);
    expect(find.byIcon(Icons.groups_outlined), findsOneWidget);
    expect(find.byIcon(Icons.person_add_outlined), findsOneWidget);
    expect(find.byIcon(Icons.people_outline), findsOneWidget);

    await tester.tap(find.text('Members'));
    await tester.pump();
    expect(openedMembers, isTrue);
  });

  testWidgets(
    'workspace card leave entry uses icon and Leave workspace label',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WorkspaceCard(
              workspace: _workspace(adminId: '1'),
              userRole: 'member',
              userId: '99',
              gitHubUsername: 'member',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();

      expect(find.text('Leave workspace'), findsOneWidget);
      expect(find.byIcon(Icons.logout_rounded), findsOneWidget);
    },
  );

  testWidgets('workspace hub overflow exposes Members & details with icon', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          githubAppInstallationProvider('ws-1').overrideWith(
            (ref) => Stream.value(
              const GitHubAppInstallationEntity(
                installationId: 1,
                status: GitHubAppInstallationStatus.active,
                repositorySelection: 'all',
              ),
            ),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            appBar: WorkspaceDetailAppBar(
              workspace: _workspace(),
              canManageWorkspace: true,
              canLeaveWorkspace: false,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Members & details'), findsOneWidget);
    expect(find.byIcon(Icons.info_outline_rounded), findsOneWidget);
  });

  testWidgets('workspace hub overflow exposes Leave workspace for members', (
    tester,
  ) async {
    final actions = _MockWorkspaceActionBloc();
    when(() => actions.state).thenReturn(WorkspaceActionInitial());
    when(() => actions.stream).thenAnswer((_) => const Stream.empty());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          githubAppInstallationProvider('ws-1').overrideWith(
            (ref) => Stream.value(
              const GitHubAppInstallationEntity(
                installationId: 1,
                status: GitHubAppInstallationStatus.active,
                repositorySelection: 'all',
              ),
            ),
          ),
        ],
        child: MaterialApp(
          home: BlocProvider<WorkspaceActionBloc>.value(
            value: actions,
            child: Scaffold(
              appBar: WorkspaceDetailAppBar(
                workspace: _workspace(adminId: '1'),
                canManageWorkspace: false,
                canLeaveWorkspace: true,
                leaveUserId: '99',
                leaveUserRole: 'member',
                leaveGithubUsername: 'member',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Leave workspace'), findsOneWidget);
    expect(find.byIcon(Icons.logout_rounded), findsOneWidget);
  });

  testWidgets(
    'workspace info exposes Invite Member and Members section for admins',
    (tester) async {
      final auth = _MockAuthBloc();
      final watchMembers = _MockWatchMembersBloc();
      final milestones = _MockWatchMilestonesBloc();
      final membership = _MockMembershipBloc();
      final profile = _MockProfileBloc();
      final actions = _MockWorkspaceActionBloc();

      when(() => auth.state).thenReturn(AuthOrgAdminSuccess(_user()));
      when(() => auth.stream).thenAnswer((_) => const Stream.empty());
      when(() => watchMembers.state).thenReturn(
        MembersLoaded([
          _member(uid: '42', username: 'owner', role: 'Workspace Admin'),
        ]),
      );
      when(() => watchMembers.stream).thenAnswer((_) => const Stream.empty());
      when(() => milestones.state).thenReturn(WatchMilestonesInitial());
      when(() => milestones.stream).thenAnswer((_) => const Stream.empty());
      when(() => membership.state).thenReturn(MembershipInitial());
      when(() => membership.stream).thenAnswer((_) => const Stream.empty());
      when(() => profile.state).thenReturn(ProfileInitial());
      when(() => profile.stream).thenAnswer((_) => const Stream.empty());
      when(() => actions.state).thenReturn(WorkspaceActionInitial());
      when(() => actions.stream).thenAnswer((_) => const Stream.empty());

      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            githubAppInstallationProvider('ws-1').overrideWith(
              (ref) => Stream.value(const GitHubAppInstallationEntity()),
            ),
          ],
          child: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: auth),
              BlocProvider<WatchMembersBloc>.value(value: watchMembers),
              BlocProvider<WatchMilestonesBloc>.value(value: milestones),
              BlocProvider<MembershipBloc>.value(value: membership),
              BlocProvider<ProfileBloc>.value(value: profile),
              BlocProvider<WorkspaceActionBloc>.value(value: actions),
            ],
            child: MaterialApp(
              home: WorkspaceInfoScreen(workspace: _workspace()),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Members'), findsWidgets);
      expect(find.text('Invite Member'), findsOneWidget);
      expect(find.byIcon(Icons.person_add_outlined), findsOneWidget);

      await tester.tap(find.text('Invite Member'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(InviteMemberSheet), findsOneWidget);
      expect(find.text('Send Invite'), findsOneWidget);
    },
  );

  testWidgets('team info exposes Invite, role change, and Remove with labels', (
    tester,
  ) async {
    final auth = _MockAuthBloc();
    final watchTeam = _MockWatchTeamMembersBloc();
    final membership = _MockMembershipBloc();
    final profile = _MockProfileBloc();
    final watchTeams = _MockWatchTeamBloc();
    final teams = _MockTeamsBloc();
    final select = _MockSelectPicture();

    when(() => auth.state).thenReturn(AuthOrgAdminSuccess(_user()));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());
    when(() => watchTeam.state).thenReturn(
      WatchTeamMembersLoaded([
        _member(uid: '42', username: 'owner', role: RepoRoles.teamLead.label),
        _member(uid: '99', username: 'dev', role: RepoRoles.developer.label),
      ]),
    );
    when(() => watchTeam.stream).thenAnswer((_) => const Stream.empty());
    when(() => membership.state).thenReturn(MembershipInitial());
    when(() => membership.stream).thenAnswer((_) => const Stream.empty());
    when(() => profile.state).thenReturn(const OrgMembersLoaded('acme', []));
    when(() => profile.stream).thenAnswer((_) => const Stream.empty());
    when(() => watchTeams.state).thenReturn(WatchTeamInitial());
    when(() => watchTeams.stream).thenAnswer((_) => const Stream.empty());
    when(() => teams.state).thenReturn(TeamsInitial());
    when(() => teams.stream).thenAnswer((_) => const Stream.empty());

    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: RepositoryProvider<SelectProfilePictureUseCase>.value(
          value: select,
          child: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: auth),
              BlocProvider<WatchTeamMembersBloc>.value(value: watchTeam),
              BlocProvider<MembershipBloc>.value(value: membership),
              BlocProvider<ProfileBloc>.value(value: profile),
              BlocProvider<WatchTeamBloc>.value(value: watchTeams),
              BlocProvider<TeamsBloc>.value(value: teams),
            ],
            child: MaterialApp(
              home: TeamInfoScreen(team: _team(), workspace: _workspace()),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Invite'), findsOneWidget);
    expect(find.byIcon(Icons.person_add_alt_1_outlined), findsOneWidget);
    expect(find.text('Members'), findsWidgets);

    await tester.tap(find.text('Invite'));
    await tester.pumpAndSettle();
    expect(find.text('Send Invite'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    final memberMenus = find.descendant(
      of: find.byType(ListTile),
      matching: find.byIcon(Icons.more_vert),
    );
    expect(memberMenus, findsWidgets);
    await tester.ensureVisible(memberMenus.last);
    await tester.tap(memberMenus.last);
    await tester.pumpAndSettle();

    expect(find.textContaining('Set as'), findsWidgets);
    expect(find.text('Remove from team'), findsOneWidget);
    expect(find.byIcon(Icons.person_remove_outlined), findsOneWidget);
  });
}

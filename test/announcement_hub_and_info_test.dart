import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/membership/bloc/watch_members_bloc/watch_members_bloc.dart';
import 'package:dev_hub/features/membership/data/model/member_model.dart';
import 'package:dev_hub/features/workspace/domain/announcement_posting.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/domain/repository/workspace_repo.dart';
import 'package:dev_hub/features/workspace/domain/usecases/workspace_usecases.dart';
import 'package:dev_hub/features/workspace/presentation/pages/announcement_info_screen.dart';
import 'package:dev_hub/features/workspace/presentation/providers/workspace_update_provider.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_hub/workspace_announcements_section.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_hub/workspace_hub_overview_tab.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockWatchMembersBloc extends Mock implements WatchMembersBloc {}

class _RecordingWorkspaceRepository implements WorkspaceRepository {
  WorkspaceParams? lastUpdate;

  @override
  Future<Either<Failure, void>> updateWorkspace(WorkspaceParams updated) async {
    lastUpdate = updated;
    return right(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

WorkspaceEntity _workspace() {
  return WorkspaceEntity(
    id: 'ws-1',
    name: 'Acme',
    orgId: 'org',
    githubOrgLogin: 'acme',
    repositoryName: 'app',
    adminId: '10',
    adminUids: const ['10'],
    memberUids: const ['10', '30'],
    announcementPosting: AnnouncementPosting.admins,
  );
}

UserEntity _user({required int githubId}) {
  return UserEntity(
    id: 'firebase-$githubId',
    githubId: githubId,
    githubUsername: 'user$githubId',
    displayName: 'User $githubId',
    avatarUrl: null,
    email: 'user$githubId@example.com',
    subscription: null,
    createdAt: DateTime.utc(2026, 1, 1),
    lastSeen: DateTime.utc(2026, 1, 1),
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue(const WatchAllMembersEvent('ws-1'));
    registerFallbackValue(WorkspaceParams(id: 'ws-1'));
  });

  testWidgets('overview shows announcements under the milestone and opens the channel', (
    tester,
  ) async {
    final auth = _MockAuthBloc();
    when(() => auth.state).thenReturn(AuthSessionRestored(_user(githubId: 30)));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());

    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: WorkspaceHubOverviewTab(
              workspace: _workspace(),
              teams: const [],
              activeMilestone: null,
              remainingOpen: 0,
              onViewMilestones: () {},
            ),
          ),
        ),
        GoRoute(
          path: AppRoutePaths.announcementChat('ws-1'),
          builder: (_, _) => const Scaffold(body: Text('announcement-chat-route')),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        child: BlocProvider<AuthBloc>.value(
          value: auth,
          child: MaterialApp.router(routerConfig: router),
        ),
      ),
    );
    await tester.pump();

    final milestoneY = tester.getTopLeft(find.text('MILESTONES')).dy;
    final announcementsY = tester.getTopLeft(find.text('Announcements')).dy;
    expect(announcementsY, greaterThan(milestoneY));
    expect(find.text('Quick Actions'), findsNothing);
    expect(find.text('Post'), findsNothing);
    expect(find.text('Create first announcement'), findsNothing);

    await tester.tap(find.byKey(const Key('entry-announcement-channel')));
    await tester.pumpAndSettle();
    expect(find.text('announcement-chat-route'), findsOneWidget);
  });

  testWidgets('announcement entry does not open the old post composer', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WorkspaceAnnouncementsSection(workspace: _workspace()),
        ),
      ),
    );

    expect(find.text('Post'), findsNothing);
    expect(find.text('Announcement channel'), findsOneWidget);
  });

  testWidgets('admin can change who posts and info has no GitHub App entry', (
    tester,
  ) async {
    final repo = _RecordingWorkspaceRepository();
    final members = _MockWatchMembersBloc();
    final member = MemberModel(
      uid: '30',
      workspaceId: 'ws-1',
      githubUsername: 'member',
      memberName: 'Member',
      memberAvatarUrl: '',
      memberEmail: 'member@example.com',
      role: 'Developer',
      invitedBy: null,
      joinedAt: DateTime.utc(2026, 1, 1),
    );
    when(() => members.state).thenReturn(MembersLoaded([member], workspaceId: 'ws-1'));
    when(() => members.stream).thenAnswer(
      (_) => Stream.value(MembersLoaded([member], workspaceId: 'ws-1')),
    );
    when(() => members.add(any())).thenReturn(null);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          updateWorkspaceUseCaseProvider.overrideWithValue(
            UpdateWorkspaceUseCase(repo),
          ),
        ],
        child: MaterialApp(
          home: BlocProvider<WatchMembersBloc>.value(
            value: members,
            child: AnnouncementInfoScreen(
              workspace: _workspace(),
              githubId: '10',
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Who can post'), findsOneWidget);
    expect(find.text('Admins only'), findsOneWidget);
    expect(find.text('Admins and team leads'), findsOneWidget);
    expect(find.text('Everyone'), findsOneWidget);
    expect(find.text('Member'), findsOneWidget);
    expect(find.textContaining('GitHub App'), findsNothing);
    expect(find.text('Add member'), findsNothing);

    await tester.tap(find.byKey(const Key('announcement-posting-everyone')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));

    expect(repo.lastUpdate?.announcementPosting, 'everyone');
  });

  testWidgets('members can read posting choices but cannot change them', (
    tester,
  ) async {
    final members = _MockWatchMembersBloc();
    when(() => members.state).thenReturn(const MembersLoaded([]));
    when(() => members.stream).thenAnswer(
      (_) => Stream.value(const MembersLoaded([])),
    );
    when(() => members.add(any())).thenReturn(null);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          updateWorkspaceUseCaseProvider.overrideWithValue(
            UpdateWorkspaceUseCase(_RecordingWorkspaceRepository()),
          ),
        ],
        child: MaterialApp(
          home: BlocProvider<WatchMembersBloc>.value(
            value: members,
            child: AnnouncementInfoScreen(
              workspace: _workspace(),
              githubId: '30',
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final tile = tester.widget<ListTile>(
      find.byKey(const Key('announcement-posting-everyone')),
    );
    expect(tile.onTap, isNull);
    expect(tile.enabled, isFalse);
    expect(find.text('Only workspace admins can change who posts.'), findsOneWidget);
  });
}

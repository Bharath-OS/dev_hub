import 'package:dev_hub/core/constants/theme.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/membership/bloc/membership_bloc.dart';
import 'package:dev_hub/features/membership/presentation/member%20invitation/pages/invite_member_sheet.dart';
import 'package:dev_hub/features/profile/bloc/profile_bloc.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockProfileBloc extends Mock implements ProfileBloc {}

class _MockMembershipBloc extends Mock implements MembershipBloc {}

class _Team extends TeamEntity {
  _Team()
    : super(
        id: 11,
        workspaceId: 'ws',
        name: 'Frontend',
        description: '',
        avatarUrl: '',
        githubTeamSlug: '',
        githubRepoName: 'app',
        githubRepoFullName: 'acme/app',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        membersIds: const [],
        teamLeadIds: const [],
        orgName: 'acme',
        privacy: 'secret',
        permission: 'push',
        memberCount: 0,
        repoCount: 1,
      );
}

void main() {
  testWidgets('invite sheet checkbox reachable at 390 with keyboard inset', (
    tester,
  ) async {
    final auth = _MockAuthBloc();
    final profile = _MockProfileBloc();
    final membership = _MockMembershipBloc();
    when(() => auth.state).thenReturn(AuthInitial());
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());
    when(() => profile.state).thenReturn(ProfileInitial());
    when(() => profile.stream).thenAnswer((_) => const Stream.empty());
    when(() => membership.state).thenReturn(MembershipInitial());
    when(() => membership.stream).thenAnswer((_) => const Stream.empty());

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);

    // Providers must wrap MaterialApp so the modal route can read them.
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: auth),
          BlocProvider<ProfileBloc>.value(value: profile),
          BlocProvider<MembershipBloc>.value(value: membership),
        ],
        child: MaterialApp(
          theme: AppTheme.appTheme,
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
                        team: _Team(),
                      ),
                    );
                  },
                  child: const Text('Open'),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final checkbox = find.text('Also grant GitHub repository access');
    expect(checkbox, findsOneWidget);
    await tester.ensureVisible(checkbox);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

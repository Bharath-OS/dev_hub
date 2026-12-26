import 'package:dev_hub/core/auth/auth_session_user.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/auth/presentation/pages/choose_org_screen.dart';
import 'package:dev_hub/features/profile/bloc/profile_bloc.dart';
import 'package:dev_hub/features/profile/presentation/profile_screen.dart';
import 'package:dev_hub/shared/domain/usecase/select_profile_picture_use_case.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockProfileBloc extends Mock implements ProfileBloc {}

class _MockSelectPicture extends Mock implements SelectProfilePictureUseCase {}

UserEntity _testUser({
  String displayName = 'Ada Lovelace',
  String githubUsername = 'ada',
}) => UserEntity(
  id: 'firebase-uid-ada',
  githubId: 42,
  githubUsername: githubUsername,
  displayName: displayName,
  email: 'ada@example.com',
  avatarUrl: '',
  subscription: null,
  createdAt: DateTime(2024, 6, 1),
  lastSeen: DateTime(2024, 6, 2),
  allOrganizations: [
    GitHubOrgInfo(id: 'org-1', login: 'acme', avatarUrl: '', role: 'admin'),
  ],
  currentOrganizationLogin: 'acme',
  currentRole: 'admin',
);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('profile and choose-org show restored GitHub identity', (
    tester,
  ) async {
    final auth = _MockAuthBloc();
    final profile = _MockProfileBloc();

    when(() => auth.stream).thenAnswer((_) => const Stream.empty());
    when(() => profile.stream).thenAnswer((_) => const Stream.empty());
    when(() => profile.state).thenReturn(ProfileInitial());

    final signedInUser = _testUser();
    when(() => auth.state).thenReturn(AuthOrgAdminSuccess(signedInUser));
    final select = _MockSelectPicture();

    await tester.pumpWidget(
      ProviderScope(
        child: RepositoryProvider<SelectProfilePictureUseCase>.value(
          value: select,
          child: MaterialApp(
            home: MultiBlocProvider(
              providers: [
                BlocProvider<AuthBloc>.value(value: auth),
                BlocProvider<ProfileBloc>.value(value: profile),
              ],
              child: const ProfileScreen(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ada Lovelace'), findsOneWidget);
    expect(find.text('@ada'), findsOneWidget);
    expect(find.text('Guest'), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<AuthBloc>.value(
          value: auth,
          child: ChooseOrgScreen(user: signedInUser),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('acme'), findsOneWidget);
    final session = userFromAuthState(AuthOrgAdminSuccess(signedInUser));
    expect(session?.githubUsername, 'ada');
    expect(session?.displayName, isNot('Guest'));
  });
}

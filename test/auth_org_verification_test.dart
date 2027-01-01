import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/domain/repository/auth_repository.dart';
import 'package:dev_hub/features/auth/domain/repository/org_repository.dart';
import 'package:dev_hub/features/auth/domain/usecases/auth_usecases/auth_logout_usecase.dart';
import 'package:dev_hub/features/auth/domain/usecases/auth_usecases/auth_usecase.dart';
import 'package:dev_hub/features/auth/domain/usecases/auth_usecases/check_log_in_usecase.dart';
import 'package:dev_hub/features/auth/domain/usecases/auth_usecases/get_current_user_usecase.dart';
import 'package:dev_hub/features/auth/domain/usecases/org_usecases/fetch_user_orgs_usecase.dart';
import 'package:dev_hub/features/auth/domain/usecases/org_usecases/update_organization_usecase.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockOrgRepository extends Mock implements OrgRepository {}

GitHubOrgInfo _org(String id, String login, String role) =>
    GitHubOrgInfo(id: id, login: login, avatarUrl: '', role: role);

UserEntity _user({
  List<GitHubOrgInfo>? orgs,
  String? currentId,
  String? currentLogin,
  String? role,
}) {
  return UserEntity(
    id: 'uid-1',
    githubId: 7,
    githubUsername: 'ada',
    displayName: 'Ada',
    email: 'ada@example.com',
    avatarUrl: '',
    subscription: null,
    createdAt: DateTime(2026),
    lastSeen: DateTime(2026),
    allOrganizations: orgs,
    currentOrganizationId: currentId,
    currentOrganizationLogin: currentLogin,
    currentRole: role,
  );
}

void main() {
  late _MockAuthRepository authRepo;
  late _MockOrgRepository orgRepo;
  late AuthBloc bloc;

  setUpAll(() {
    registerFallbackValue(_user());
    registerFallbackValue(_org('1', 'acme', 'admin'));
  });

  setUp(() {
    authRepo = _MockAuthRepository();
    orgRepo = _MockOrgRepository();
    bloc = AuthBloc(
      AuthUseCase(authRepo),
      FetchUserOrgsUseCase(orgRepo),
      GetCurrentUserUseCase(authRepo),
      UpdateOrganizationUseCase(orgRepo),
      CheckLogInUsecase(authRepo),
      AuthLogoutUseCase(authRepo),
    );
  });

  tearDown(() => bloc.close());

  test('login with two organizations emits the chooser state', () async {
    final fetched = _user(
      orgs: [_org('1', 'acme', 'admin'), _org('2', 'beta', 'member')],
    );
    when(
      () => orgRepo.fetchOrganizations(any()),
    ).thenAnswer((_) async => right(fetched));

    bloc.add(AuthOrgVerification(_user()));
    await expectLater(bloc.stream, emitsThrough(isA<AuthOrgSuccess>()));
    expect(bloc.state, isA<AuthOrgSuccess>());
    verifyNever(
      () => orgRepo.updateCurrentOrganization(
        user: any(named: 'user'),
        selectedOrg: any(named: 'selectedOrg'),
      ),
    );
  });

  test('login with one organization and no current org auto-selects', () async {
    final only = _org('1', 'acme', 'admin');
    final fetched = _user(orgs: [only]);
    final selected = _user(
      orgs: [only],
      currentId: '1',
      currentLogin: 'acme',
      role: 'admin',
    );
    when(
      () => orgRepo.fetchOrganizations(any()),
    ).thenAnswer((_) async => right(fetched));
    when(
      () => orgRepo.updateCurrentOrganization(
        user: any(named: 'user'),
        selectedOrg: any(named: 'selectedOrg'),
      ),
    ).thenAnswer((_) async => right(selected));

    bloc.add(AuthOrgVerification(_user()));
    await expectLater(bloc.stream, emitsThrough(isA<AuthOrgAdminSuccess>()));
    expect(bloc.state, isA<AuthOrgAdminSuccess>());
  });

  test('signed-in refresh keeps the current organization', () async {
    final current = _user(
      orgs: [_org('1', 'acme', 'admin')],
      currentId: '1',
      currentLogin: 'acme',
      role: 'admin',
    );
    final fetched = _user(
      orgs: [_org('1', 'acme', 'admin')],
      currentId: '1',
      currentLogin: 'acme',
      role: 'admin',
    );
    when(
      () => orgRepo.fetchOrganizations(any()),
    ).thenAnswer((_) async => right(fetched));

    bloc.add(AuthOrgVerification(current));
    await bloc.stream.firstWhere(
      (state) =>
          state is AuthOrgAdminSuccess ||
          state is AuthOrgSuccess ||
          state is AuthOrgMember,
    );

    final user = (bloc.state as AuthenticatedState).user;
    expect(user.currentOrganizationLogin, 'acme');
    expect(user.allOrganizations, hasLength(1));
    verifyNever(
      () => orgRepo.updateCurrentOrganization(
        user: any(named: 'user'),
        selectedOrg: any(named: 'selectedOrg'),
      ),
    );
  });
}

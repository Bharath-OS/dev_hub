import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthBloc extends Mock implements AuthBloc {}

UserEntity integrationAuthUser({
  String id = 'admin-1',
  int githubId = 1,
  String githubUsername = 'dev',
  String displayName = 'Dev',
}) => UserEntity(
  id: id,
  githubId: githubId,
  githubUsername: githubUsername,
  displayName: displayName,
  avatarUrl: '',
  email: '$githubUsername@example.com',
  subscription: null,
  createdAt: DateTime.utc(2026),
  lastSeen: DateTime.utc(2026),
  currentOrganizationId: 'org-1',
  currentOrganizationLogin: 'acme',
  currentRole: 'admin',
);

MockAuthBloc mockAuthenticatedAuthBloc({UserEntity? user}) {
  final auth = MockAuthBloc();
  final resolved = user ?? integrationAuthUser();
  when(() => auth.state).thenReturn(AuthOrgAdminSuccess(resolved));
  when(() => auth.stream).thenAnswer((_) => const Stream.empty());
  return auth;
}

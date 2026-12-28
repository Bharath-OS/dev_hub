import 'package:dev_hub/core/auth/auth_session_user.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

UserEntity _user() => UserEntity(
  id: 'firebase-1',
  githubId: 42,
  githubUsername: 'owner',
  displayName: 'Owner',
  avatarUrl: '',
  email: 'owner@example.com',
  subscription: null,
  createdAt: DateTime(2026),
  lastSeen: DateTime(2026),
  currentOrganizationId: '1',
  currentOrganizationLogin: 'acme',
  currentRole: 'admin',
);

void main() {
  test('home stays closed while sign-in or org verification is in flight', () {
    final user = _user();
    expect(authSessionReadyForHome(AuthLoading()), isFalse);
    expect(authSessionReadyForHome(AuthSuccess(user)), isFalse);
    expect(authSessionReadyForHome(AuthOrgVerifying(user)), isFalse);
    expect(authSessionReadyForHome(AuthOrgSuccess(user)), isFalse);
  });

  test('home can load after session restore or a finished org check', () {
    final user = _user();
    expect(authSessionReadyForHome(AuthSessionRestored(user)), isTrue);
    expect(authSessionReadyForHome(AuthOrgAdminSuccess(user)), isTrue);
    expect(authSessionReadyForHome(AuthOrgMember(user)), isTrue);
    expect(authSessionReadyForHome(AuthOrgUpdateSuccess(user)), isTrue);
  });
}

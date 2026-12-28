import 'package:dev_hub/core/auth/auth_session_user.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

UserEntity _user({required int githubId}) => UserEntity(
  id: 'firebase-1',
  githubId: githubId,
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
  test('session checking is not treated as resolved profile error', () {
    expect(isAuthSessionResolved(AuthSessionChecking()), isFalse);
    expect(isAuthSessionResolved(AuthInitial()), isFalse);
    expect(isAuthSessionResolved(AuthLoading()), isFalse);
  });

  test('restored user with githubId is available for workspace watch', () {
    final user = userFromAuthState(AuthSessionRestored(_user(githubId: 42)));
    expect(user, isNotNull);
    expect(user!.githubId, 42);
  });

  test('authenticated user with missing githubId is detectable', () {
    final user = userFromAuthState(AuthSessionRestored(_user(githubId: 0)));
    expect(user, isNotNull);
    expect(user!.githubId, 0);
    expect(isAuthSessionResolved(AuthSessionRestored(user)), isTrue);
  });
}

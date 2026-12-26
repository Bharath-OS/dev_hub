import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/splash_auth_navigation.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

UserEntity _user() => UserEntity(
      id: 'u1',
      githubId: 1,
      githubUsername: 'dev',
      displayName: 'Dev',
      email: 'dev@example.com',
      avatarUrl: '',
      subscription: null,
      createdAt: DateTime(2024),
      lastSeen: DateTime(2024),
    );

void main() {
  group('splashAuthDestinationFor', () {
    test('session missing sends user to auth', () {
      expect(
        splashAuthDestinationFor(AuthSessionNotFound()),
        SplashAuthDestination.auth,
      );
    });

    test('restored session opens home', () {
      expect(
        splashAuthDestinationFor(AuthSessionRestored(_user())),
        SplashAuthDestination.home,
      );
    });

    test('multiple organizations open choose-org (not home)', () {
      expect(
        splashAuthDestinationFor(AuthOrgSuccess(_user())),
        SplashAuthDestination.chooseOrg,
      );
    });

    test('fresh login triggers org verification', () {
      expect(
        splashAuthDestinationFor(AuthSuccess(_user())),
        SplashAuthDestination.verifyOrg,
      );
    });

    test('no organization screen when org list empty', () {
      expect(
        splashAuthDestinationFor(AuthNoOrganization(_user())),
        SplashAuthDestination.noOrganization,
      );
    });
  });
}
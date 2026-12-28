import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/auth/data/datasource/local/auth_local_database_interface.dart';
import 'package:dev_hub/features/auth/data/datasource/remote/auth_remote_data_source.dart';
import 'package:dev_hub/features/auth/data/datasource/remote/auth_remote_database_interface.dart';
import 'package:dev_hub/features/auth/data/models/user_model.dart';
import 'package:dev_hub/features/auth/data/repository/auth_repository_impl.dart';
import 'package:dev_hub/shared/data/datasources/local/token_manager.dart';
import 'package:dev_hub/shared/services/fcm_token_service.dart';
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}

class _MockLocalDb extends Mock implements AuthLocalDatabaseInterface {}

class _MockRemoteDb extends Mock implements AuthRemoteDatabaseInterface {}

class _MockFirebaseAuth extends Mock implements FirebaseAuth {}

class _MockUser extends Mock implements User {}

class _MockTokenManager extends Mock implements TokenManager {}

class _FakeGitHubUserInfo implements UserInfo {
  _FakeGitHubUserInfo();

  @override
  final String uid = '4242';

  @override
  String? get displayName => 'bharath-os';

  @override
  String? get email => 'b@users.noreply.github.com';

  @override
  String? get photoURL => 'https://avatars.githubusercontent.com/u/$uid';

  @override
  String get providerId => 'github.com';

  @override
  String? get phoneNumber => null;
}

class _MockFcm extends Mock implements FcmTokenService {}

void main() {
  late AuthRepositoryImpl repository;
  late _MockAuthRemoteDataSource authService;
  late _MockLocalDb localDb;
  late _MockRemoteDb remoteDb;
  late _MockFirebaseAuth firebaseAuth;
  late _MockUser firebaseUser;
  late _MockTokenManager tokenManager;
  late _MockFcm fcm;

  setUpAll(() {
    registerFallbackValue(<String, dynamic>{});
  });

  setUp(() {
    authService = _MockAuthRemoteDataSource();
    localDb = _MockLocalDb();
    remoteDb = _MockRemoteDb();
    firebaseAuth = _MockFirebaseAuth();
    firebaseUser = _MockUser();
    tokenManager = _MockTokenManager();
    fcm = _MockFcm();
    repository = AuthRepositoryImpl(
      remoteDB: remoteDb,
      authService: authService,
      localDB: localDb,
      firebaseAuth: firebaseAuth,
      tokenManager: tokenManager,
      fcmTokenService: fcm,
    );
  });

  test(
    'restores session from Firebase when local isAuthenticated flag is false',
    () async {
      when(() => localDb.getIsAuthenticated()).thenAnswer((_) async => false);
      when(() => firebaseAuth.currentUser).thenReturn(firebaseUser);
      when(() => firebaseUser.uid).thenReturn('uid-1');
      when(() => firebaseUser.providerData).thenReturn([_FakeGitHubUserInfo()]);
      when(() => firebaseUser.getIdToken()).thenAnswer((_) async => 'id-token');

      final incomplete = UserModel(
        id: 'uid-1',
        githubId: 0,
        githubUsername: '',
        displayName: 'Bharath',
        email: 'b@users.noreply.github.com',
        avatarUrl: '',
        createdAt: DateTime(2024, 1, 1),
        lastSeen: DateTime(2024, 1, 2),
      );
      when(
        () => remoteDb.getUser(id: any(named: 'id')),
      ).thenAnswer((_) async => incomplete);
      when(
        () => remoteDb.updateUser(
          userId: any(named: 'userId'),
          fields: any(named: 'fields'),
        ),
      ).thenAnswer((_) async {});
      when(
        () => fcm.requestPermissionAndGetToken(),
      ).thenAnswer((_) async => null);
      when(() => fcm.onTokenRefresh).thenAnswer((_) => const Stream.empty());
      when(() => localDb.setIsAuthenticated(true)).thenAnswer((_) async {});

      final result = await repository.getCurrentUser();

      expect(result.isRight(), isTrue);
      final user = result.getOrElse((_) => throw StateError('expected user'));
      expect(user, isNotNull);
      expect(user!.githubId, 4242);
      expect(user.githubUsername, 'bharath-os');
      verify(() => localDb.setIsAuthenticated(true)).called(1);
    },
  );

  test('returns null when Firebase has no current user', () async {
    when(() => localDb.getIsAuthenticated()).thenAnswer((_) async => true);
    when(() => firebaseAuth.currentUser).thenReturn(null);
    when(() => localDb.setIsAuthenticated(false)).thenAnswer((_) async {});

    final result = await repository.getCurrentUser();
    expect(result, right(null));
  });

  test(
    'returns left when Firestore user missing and Firebase has no github provider',
    () async {
      when(() => localDb.getIsAuthenticated()).thenAnswer((_) async => true);
      when(() => firebaseAuth.currentUser).thenReturn(firebaseUser);
      when(() => firebaseUser.uid).thenReturn('uid-2');
      when(() => firebaseUser.providerData).thenReturn([]);
      when(() => firebaseUser.getIdToken()).thenAnswer((_) async => 'id-token');
      when(() => remoteDb.getUser(id: 'uid-2')).thenAnswer((_) async => null);
      when(() => localDb.setIsAuthenticated(false)).thenAnswer((_) async {});
      when(() => localDb.setIsLoggedIn(value: false)).thenAnswer((_) async {});

      final result = await repository.getCurrentUser();
      expect(result.isLeft(), isTrue);
      result.fold(
        (failure) => expect(failure, isA<AuthFailure>()),
        (_) => fail('expected left'),
      );
    },
  );
}

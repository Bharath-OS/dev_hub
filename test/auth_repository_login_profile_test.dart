import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/auth/data/datasource/local/auth_local_database_interface.dart';
import 'package:dev_hub/features/auth/data/datasource/remote/auth_remote_data_source.dart';
import 'package:dev_hub/features/auth/data/datasource/remote/auth_remote_database_interface.dart';
import 'package:dev_hub/features/auth/data/models/user_model.dart';
import 'package:dev_hub/features/auth/data/repository/auth_repository_impl.dart';
import 'package:dev_hub/shared/data/datasources/local/token_manager.dart';
import 'package:dev_hub/shared/services/fcm_token_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}

class _MockLocalDb extends Mock implements AuthLocalDatabaseInterface {}

class _MockRemoteDb extends Mock implements AuthRemoteDatabaseInterface {}

class _MockFirebaseAuth extends Mock implements FirebaseAuth {}

class _MockUser extends Mock implements User {}

class _MockTokenManager extends Mock implements TokenManager {}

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

  final githubUser = UserModel(
    id: 'uid-1',
    githubId: 42,
    githubUsername: 'octocat',
    displayName: 'Octocat',
    email: 'octocat@example.com',
    avatarUrl: 'https://example.com/a.png',
    createdAt: DateTime.utc(2024, 1, 2),
    lastSeen: DateTime.utc(2024, 1, 2),
  );

  setUpAll(() {
    registerFallbackValue(githubUser);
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

    when(() => authService.authenticate()).thenAnswer(
      (_) async => (githubUser, 'gh-token'),
    );
    when(() => tokenManager.updateToken(any())).thenAnswer((_) async {});
    when(() => localDb.setIsAuthenticated(true)).thenAnswer((_) async {});
    when(() => firebaseAuth.currentUser).thenReturn(firebaseUser);
    when(() => firebaseUser.displayName).thenReturn('Octocat');
    when(() => firebaseUser.photoURL).thenReturn('https://example.com/a.png');
    when(() => firebaseUser.getIdToken()).thenAnswer((_) async => 'id-token');
    when(() => firebaseUser.getIdToken(true)).thenAnswer((_) async => 'fresh');
    when(
      () => fcm.requestPermissionAndGetToken(),
    ).thenAnswer((_) async => null);
    when(() => fcm.onTokenRefresh).thenAnswer((_) => const Stream.empty());
    when(() => remoteDb.saveUser(
        user: any(named: 'user'),
        stampCreatedAt: any(named: 'stampCreatedAt'),
      )).thenAnswer(
      (_) async {},
    );
  });

  test('refreshes the ID token before reading the Firestore profile', () async {
    final order = <String>[];
    when(() => firebaseUser.getIdToken()).thenAnswer((_) async {
      order.add('token');
      return 'id-token';
    });
    when(() => remoteDb.getUser(id: 'uid-1')).thenAnswer((_) async {
      order.add('read');
      return githubUser;
    });
    when(() => remoteDb.saveUser(
        user: any(named: 'user'),
        stampCreatedAt: any(named: 'stampCreatedAt'),
      )).thenAnswer((
      _,
    ) async {
      order.add('write');
    });

    final result = await repository.githubAuthentication();

    expect(result.isRight(), isTrue);
    expect(order.take(3), ['token', 'read', 'write']);
  });

  test('retries the profile write after a permission-denied response', () async {
    when(() => remoteDb.getUser(id: 'uid-1')).thenAnswer((_) async => githubUser);

    var writes = 0;
    when(() => remoteDb.saveUser(
        user: any(named: 'user'),
        stampCreatedAt: any(named: 'stampCreatedAt'),
      )).thenAnswer((
      _,
    ) async {
      writes++;
      if (writes == 1) {
        throw Failure(
          '[cloud_firestore/permission-denied] Missing or insufficient permissions.',
        );
      }
    });

    final result = await repository.githubAuthentication();

    expect(result.isRight(), isTrue);
    expect(writes, 2);
    verify(() => firebaseUser.getIdToken(true)).called(1);
  });
}

import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/shared/data/datasources/local/token_manager.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repository/auth_repository.dart';
import '../datasource/local/auth_local_database_interface.dart';
import '../datasource/remote/auth_remote_data_source.dart';
import '../datasource/remote/auth_remote_database_interface.dart';
import '../models/user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _authService;
  final AuthLocalDatabaseInterface _localDB;
  final AuthRemoteDatabaseInterface _remoteDB;
  final FirebaseAuth _firebaseAuth;
  final TokenManager _tokenManager;

  AuthRepositoryImpl({
    required this._remoteDB,
    required this._authService,
    required this._localDB,
    required this._firebaseAuth,
    required this._tokenManager,
  });

  @override
  Future<Either<Failure, UserEntity>> githubAuthentication() async {
    try {
      final (userModel, accessToken) = await _authService.authenticate();

      if (accessToken == null || accessToken.isEmpty) {
        return left(
          Failure("GitHub authentication failed: Access token missing"),
        );
      }

      // Save token locally for subsequent API calls
      await _tokenManager.updateToken(accessToken);

      // Sets isAuthenticated flag locally
      await _localDB.setIsAuthenticated(true);

      // Save the basic user profile to the remote database.
      // A picture the user uploaded to this app always wins, because GitHub
      // sends its own avatar on every sign-in and would otherwise replace it.
      // The provider avatar is only used as a fallback for a first-time user.
      final existingUser = await _remoteDB.getUser(id: userModel.id);
      UserModel userToSave = userModel;
      if (existingUser != null) {
        if (existingUser.displayName.isNotEmpty) {
          userToSave = userToSave.copyWith(
            displayName: existingUser.displayName,
          );
        }
        final storedAvatar = existingUser.avatarUrl?.trim() ?? '';
        if (storedAvatar.isNotEmpty) {
          userToSave = userToSave.copyWith(avatarUrl: storedAvatar);
        }
      }
      await _remoteDB.saveUser(user: userToSave);

      // Keep the Firebase Auth photoPath in step with Firestore so the stored
      // avatar is reused the next time the session is restored.
      final authAvatar = _firebaseAuth.currentUser?.photoURL?.trim() ?? '';
      final resolvedAvatar = userToSave.avatarUrl?.trim() ?? '';
      if (resolvedAvatar.isNotEmpty && resolvedAvatar != authAvatar) {
        await _firebaseAuth.currentUser?.updatePhotoURL(resolvedAvatar);
      }

      return right(userToSave);
    } catch (e) {
      if (e is Failure) return left(e);
      return left(Failure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserEntity?>> getCurrentUser() async {
    try {
      //checks if the user is authenticated or not.
      final isAuthenticated = await _localDB.getIsAuthenticated();
      if (!isAuthenticated) return right(null);

      //checks Firebase session.
      final currentFirebaseUser = _firebaseAuth.currentUser;
      if (currentFirebaseUser == null) {
        await _localDB.setIsAuthenticated(false);
        return right(null);
      }

      //verifies firestore document exists.
      final userModel = await _remoteDB.getUser(id: currentFirebaseUser.uid);
      if (userModel == null) {
        await _localDB.setIsAuthenticated(false);
        await _localDB.setIsLoggedIn(value: false);
        return left(AuthFailure("User data not found in database."));
      }

      // 1. Fetch the GitHub access token from local storage
      final localToken = await _tokenManager.getToken();

      // 2. Attach the token to the user model so subsequent API calls don't fail
      // final userWithToken = userModel.copyWith(githubAccessToken: localToken);

      return right(userModel);
    } catch (e) {
      if (e is Failure) return left(e);
      return left(Failure('Failed to restore session: ${e.toString()}'));
    }
  }

  @override
  Future<bool> isLoggedIn() async {
    return await _localDB.getIsLoggedIn();
  }

  @override
  Future<Either<Failure, void>> logOut() async {
    try {
      //Signs out the user from firebase auth
      await _authService.signOut();

      //clears the user token locally
      await _tokenManager.clearToken();

      //sets the isLoggedIn and isAuthenticated flags to false
      await _localDB.setIsLoggedIn(value: false);
      await _localDB.setIsAuthenticated(false);
      return right(null);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }
}

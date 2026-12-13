import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/shared/data/datasources/local/token_manager.dart';
import 'package:dev_hub/shared/services/fcm_token_service.dart';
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
  final FcmTokenService _fcmTokenService;

  StreamSubscription<String>? _fcmRefreshSub;

  AuthRepositoryImpl({
    required this._remoteDB,
    required this._authService,
    required this._localDB,
    required this._firebaseAuth,
    required this._tokenManager,
    required this._fcmTokenService,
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

      // Save the user profile to the remote database.
      // If the user already exists in Firestore, preserve their custom displayName,
      // custom avatar, previously selected organization, and workspace associations
      // so GitHub OAuth login does not overwrite them.
      final existingUser = await _remoteDB.getUser(id: userModel.id);
      UserModel userToSave;
      if (existingUser != null) {
        final resolvedDisplayName = existingUser.displayName.trim().isNotEmpty
            ? existingUser.displayName
            : userModel.displayName;
        final resolvedAvatar =
            (existingUser.avatarUrl?.trim().isNotEmpty ?? false)
            ? existingUser.avatarUrl
            : userModel.avatarUrl;

        userToSave = existingUser.copyWith(
          displayName: resolvedDisplayName,
          avatarUrl: resolvedAvatar,
          lastSeen: DateTime.now(),
          githubId: userModel.githubId,
          githubUsername: userModel.githubUsername,
          email: userModel.email.isNotEmpty
              ? userModel.email
              : existingUser.email,
        );
      } else {
        userToSave = userModel;
      }

      final fcmToken = await _fcmTokenService.requestPermissionAndGetToken();
      if (fcmToken != null && fcmToken.isNotEmpty) {
        userToSave = userToSave.copyWith(fcmToken: fcmToken);
      }

      await _remoteDB.saveUser(user: userToSave);
      _listenForTokenRefresh(userToSave.id);

      // Keep Firebase Auth displayName and photoURL in sync with Firestore
      final currentAuthUser = _firebaseAuth.currentUser;
      if (currentAuthUser != null) {
        if (userToSave.displayName.isNotEmpty &&
            currentAuthUser.displayName != userToSave.displayName) {
          await currentAuthUser.updateDisplayName(userToSave.displayName);
        }
        final authAvatar = currentAuthUser.photoURL?.trim() ?? '';
        final resolvedAvatar = userToSave.avatarUrl?.trim() ?? '';
        if (resolvedAvatar.isNotEmpty && resolvedAvatar != authAvatar) {
          await currentAuthUser.updatePhotoURL(resolvedAvatar);
        }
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

      // Refresh FCM token on session restore so pushes stay deliverable.
      await _persistLatestFcmToken(userModel.id);
      _listenForTokenRefresh(userModel.id);

      final refreshed = await _remoteDB.getUser(id: currentFirebaseUser.uid);
      return right(refreshed ?? userModel);
    } catch (e) {
      if (e is Failure) return left(e);
      return left(Failure('Failed to restore session: ${e.toString()}'));
    }
  }

  Future<void> _persistLatestFcmToken(String userId) async {
    if (userId.isEmpty) return;
    try {
      final token = await _fcmTokenService.requestPermissionAndGetToken();
      if (token == null || token.isEmpty) return;
      await _remoteDB.updateUser(
        userId: userId,
        fields: {'fcmToken': token},
      );
    } catch (_) {
      // Non-fatal: auth should succeed even if push setup fails.
    }
  }

  void _listenForTokenRefresh(String userId) {
    if (userId.isEmpty) return;
    _fcmRefreshSub?.cancel();
    _fcmRefreshSub = _fcmTokenService.onTokenRefresh.listen((token) async {
      if (token.isEmpty) return;
      try {
        await _remoteDB.updateUser(
          userId: userId,
          fields: {'fcmToken': token},
        );
      } catch (_) {
        // Ignore refresh write failures; next login will retry.
      }
    });
  }

  @override
  Future<bool> isLoggedIn() async {
    return await _localDB.getIsLoggedIn();
  }

  @override
  Future<Either<Failure, void>> logOut() async {
    try {
      await _fcmRefreshSub?.cancel();
      _fcmRefreshSub = null;

      final uid = _firebaseAuth.currentUser?.uid;
      if (uid != null && uid.isNotEmpty) {
        try {
          await _remoteDB.updateUser(
            userId: uid,
            fields: {'fcmToken': FieldValue.delete()},
          );
        } catch (_) {
          // Best-effort token cleanup on logout.
        }
      }
      await _fcmTokenService.deleteToken();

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

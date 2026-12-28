import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/shared/data/datasources/local/token_manager.dart';
import 'package:dev_hub/shared/services/fcm_token_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repository/auth_repository.dart';
import '../../domain/github_auth_failure_messages.dart';
import '../../domain/session_user_resolver.dart';
import '../datasource/local/auth_local_database_interface.dart';
import '../datasource/remote/auth_remote_data_source.dart';
import '../datasource/remote/auth_remote_database_interface.dart';
import '../models/user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource authService;
  final AuthLocalDatabaseInterface localDB;
  final AuthRemoteDatabaseInterface remoteDB;
  final FirebaseAuth firebaseAuth;
  final TokenManager tokenManager;
  final FcmTokenService fcmTokenService;

  StreamSubscription<String>? _fcmRefreshSub;

  AuthRepositoryImpl({
    required this.remoteDB,
    required this.authService,
    required this.localDB,
    required this.firebaseAuth,
    required this.tokenManager,
    required this.fcmTokenService,
  });

  @override
  Future<Either<Failure, UserEntity>> githubAuthentication() async {
    try {
      final (userModel, accessToken) = await authService.authenticate();

      if (accessToken == null || accessToken.isEmpty) {
        debugPrint(
          'Unmapped auth error (hidden from user): Access token missing',
        );
        return left(AuthFailure(kGitHubSignInGenericMessage));
      }

      // Save token locally for subsequent API calls
      await tokenManager.updateToken(accessToken);

      // Sets isAuthenticated flag locally
      await localDB.setIsAuthenticated(true);

      // Save the user profile to the remote database.
      // If the user already exists in Firestore, preserve their custom displayName,
      // custom avatar, previously selected organization, and workspace associations
      // so GitHub OAuth login does not overwrite them.
      final existingUser = await remoteDB.getUser(id: userModel.id);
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

      final fcmToken = await fcmTokenService.requestPermissionAndGetToken();
      if (fcmToken != null && fcmToken.isNotEmpty) {
        userToSave = userToSave.copyWith(fcmToken: fcmToken);
      }

      await remoteDB.saveUser(user: userToSave);
      _listenForTokenRefresh(userToSave.id);

      // Keep Firebase Auth displayName and photoURL in sync with Firestore
      final currentAuthUser = firebaseAuth.currentUser;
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
        // Force Firestore to see the new credentials before home queries.
        await currentAuthUser.getIdToken();
      }

      return right(userToSave);
    } catch (e) {
      // Always route through the mapper — never pass through raw Failure text.
      return left(AuthFailure(githubAuthFailureMessage(e)));
    }
  }

  @override
  Future<Either<Failure, UserEntity?>> getCurrentUser() async {
    try {
      final currentFirebaseUser = firebaseAuth.currentUser;
      if (currentFirebaseUser == null) {
        await localDB.setIsAuthenticated(false);
        return right(null);
      }

      // Cold start already has a persisted session, but refresh the ID token
      // before the first Firestore read so rules see request.auth.
      await currentFirebaseUser.getIdToken();

      final githubProvider = SessionUserResolver.githubProviderFrom(
        currentFirebaseUser,
      );

      var userModel = await remoteDB.getUser(id: currentFirebaseUser.uid);
      if (userModel == null) {
        if (githubProvider == null) {
          await localDB.setIsAuthenticated(false);
          await localDB.setIsLoggedIn(value: false);
          return left(AuthFailure('User data not found in database.'));
        }
        userModel = SessionUserResolver.userModelFromFirebaseProfile(
          firebaseUid: currentFirebaseUser.uid,
          provider: githubProvider,
          firebaseEmail: currentFirebaseUser.email,
          firebaseDisplayName: currentFirebaseUser.displayName,
          firebasePhotoUrl: currentFirebaseUser.photoURL,
        );
        await remoteDB.saveUser(user: userModel);
      } else {
        final beforeEnrich = userModel;
        userModel = SessionUserResolver.enrichWithGitHubProvider(
          userModel,
          githubProvider,
        );
        if (SessionUserResolver.needsGitHubFieldsPersisted(
          beforeEnrich,
          userModel,
        )) {
          await remoteDB.updateUser(
            userId: userModel.id,
            fields: {
              'githubId': userModel.githubId,
              'githubUsername': userModel.githubUsername,
              if (beforeEnrich.displayName.trim().isEmpty &&
                  userModel.displayName.trim().isNotEmpty)
                'displayName': userModel.displayName,
              if (beforeEnrich.email.trim().isEmpty &&
                  userModel.email.trim().isNotEmpty)
                'email': userModel.email,
            },
          );
        }
      }

      await localDB.setIsAuthenticated(true);

      // Refresh FCM token on session restore so pushes stay deliverable.
      await _persistLatestFcmToken(userModel.id);
      _listenForTokenRefresh(userModel.id);

      final refreshed = await remoteDB.getUser(id: currentFirebaseUser.uid);
      final resolved = SessionUserResolver.enrichWithGitHubProvider(
        refreshed ?? userModel,
        githubProvider,
      );
      return right(resolved);
    } catch (e) {
      return left(AuthFailure(githubAuthFailureMessage(e)));
    }
  }

  Future<void> _persistLatestFcmToken(String userId) async {
    if (userId.isEmpty) return;
    try {
      final token = await fcmTokenService.requestPermissionAndGetToken();
      if (token == null || token.isEmpty) return;
      await remoteDB.updateUser(userId: userId, fields: {'fcmToken': token});
    } catch (_) {
      // Non-fatal: auth should succeed even if push setup fails.
    }
  }

  void _listenForTokenRefresh(String userId) {
    if (userId.isEmpty) return;
    _fcmRefreshSub?.cancel();
    _fcmRefreshSub = fcmTokenService.onTokenRefresh.listen((token) async {
      if (token.isEmpty) return;
      try {
        await remoteDB.updateUser(userId: userId, fields: {'fcmToken': token});
      } catch (_) {
        // Ignore refresh write failures; next login will retry.
      }
    });
  }

  @override
  Future<bool> isLoggedIn() async {
    return await localDB.getIsLoggedIn();
  }

  @override
  Future<Either<Failure, void>> logOut() async {
    try {
      await _fcmRefreshSub?.cancel();
      _fcmRefreshSub = null;

      final uid = firebaseAuth.currentUser?.uid;
      if (uid != null && uid.isNotEmpty) {
        try {
          await remoteDB.updateUser(
            userId: uid,
            fields: {'fcmToken': FieldValue.delete()},
          );
        } catch (_) {
          // Best-effort token cleanup on logout.
        }
      }
      await fcmTokenService.deleteToken();

      //Signs out the user from firebase auth
      await authService.signOut();

      //clears the user token locally
      await tokenManager.clearToken();

      //sets the isLoggedIn and isAuthenticated flags to false
      await localDB.setIsLoggedIn(value: false);
      await localDB.setIsAuthenticated(false);
      return right(null);
    } catch (error) {
      return left(AuthFailure(authLogoutFailureMessage(error)));
    }
  }
}

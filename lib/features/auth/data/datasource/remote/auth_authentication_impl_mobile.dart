import 'package:firebase_auth/firebase_auth.dart';

import '../../../domain/github_login_scopes.dart';
import '../../models/user_model.dart';
import 'auth_remote_data_source.dart';

GithubAuthProvider _githubProvider() {
  final githubProvider = GithubAuthProvider();
  for (final scope in githubLoginScopes) {
    githubProvider.addScope(scope);
  }
  githubProvider.setCustomParameters({'prompt': 'select_account'});
  return githubProvider;
}

class AuthenticationImpl implements AuthRemoteDataSource {
  final FirebaseAuth _firebaseAuth;
  AuthenticationImpl(this._firebaseAuth);

  @override
  Future<(UserModel, String?)> authenticate() async {
    final credential = await _firebaseAuth.signInWithProvider(
      _githubProvider(),
    );

    if (credential.user == null) {
      throw Exception('Authentication failed');
    }

    final token = credential.credential?.accessToken;
    final userModel = UserModel.fromRemoteSource(credential: credential);
    return (userModel, token);
  }

  @override
  Future<void> signOut() => _firebaseAuth.signOut();

  @override
  User? getCurrentUser() => _firebaseAuth.currentUser;
}

import 'package:firebase_auth/firebase_auth.dart';

import '../../../../../shared/data/datasources/remote/github_api_data_source.dart';
import '../../../domain/github_login_scopes.dart';
import '../../models/user_model.dart';
import 'auth_remote_data_source.dart';
import 'github_sign_in_completion.dart';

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
  final GithubApiDataSource _githubApi;

  AuthenticationImpl(this._firebaseAuth, this._githubApi);

  @override
  Future<(UserModel, String?)> authenticate() async {
    final credential = await _firebaseAuth.signInWithProvider(
      _githubProvider(),
    );

    if (credential.user == null) {
      throw Exception('Authentication failed');
    }

    final token = credential.credential?.accessToken;
    final userModel = await completeGitHubSignInProfile(
      credential: credential,
      githubApi: _githubApi,
      signOut: signOut,
    );
    return (userModel, token);
  }

  @override
  Future<void> signOut() => _firebaseAuth.signOut();

  @override
  User? getCurrentUser() => _firebaseAuth.currentUser;
}

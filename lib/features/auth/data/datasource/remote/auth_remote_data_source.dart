import 'package:firebase_auth/firebase_auth.dart';
import '../../../domain/github_login_scopes.dart';
import '../../models/user_model.dart';

abstract interface class AuthRemoteDataSource {
  Future<(UserModel, String?)> authenticate();

  User? getCurrentUser();

  Future<void> signOut();
}

class AuthenticationImpl implements AuthRemoteDataSource {
  final FirebaseAuth _firebaseAuth;
  AuthenticationImpl(this._firebaseAuth);

  @override
  Future<(UserModel, String?)> authenticate() async {
    final githubProvider = GithubAuthProvider();

    for (final scope in githubLoginScopes) {
      githubProvider.addScope(scope);
    }

    // Prompt user to select account each time
    githubProvider.setCustomParameters({'prompt': 'select_account'});

    final credential = await _firebaseAuth.signInWithProvider(githubProvider);

    if (credential.user == null) {
      throw Exception("Authentication failed");
    }

    // Access token for GitHub API calls. Never log the token.
    final token = credential.credential?.accessToken;

    final userModel = UserModel.fromRemoteSource(credential: credential);

    return (userModel, token);
  }

  @override
  Future<void> signOut() async {
    await _firebaseAuth.signOut();
  }

  @override
  User? getCurrentUser() {
    return _firebaseAuth.currentUser;
  }
}

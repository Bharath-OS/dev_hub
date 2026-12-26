import 'package:firebase_auth/firebase_auth.dart';

import '../../models/user_model.dart';

export 'auth_authentication_impl.dart' show AuthenticationImpl;

abstract interface class AuthRemoteDataSource {
  Future<(UserModel, String?)> authenticate();

  User? getCurrentUser();

  Future<void> signOut();
}

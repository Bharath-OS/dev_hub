import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';

/// Signed-in user for UI and data loads, including in-flight org refresh.
UserEntity? userFromAuthState(AuthState state) {
  return switch (state) {
    AuthenticatedState(:final user) => user,
    AuthOrgVerifying(:final user) => user,
    AuthOrgError(:final user) => user,
    AuthNoOrganization(:final user) => user,
    _ => null,
  };
}

bool isAuthSessionResolved(AuthState state) {
  return state is AuthenticatedState ||
      state is AuthSessionNotFound ||
      state is AuthFailure;
}

/// Home may load Firestore only after login or session restore has finished.
///
/// [AuthSuccess] is intentionally excluded: organization verification is still
/// in flight, and the auth screen owns the next navigation.
bool authSessionReadyForHome(AuthState state) {
  return state is AuthSessionRestored ||
      state is AuthOrgAdminSuccess ||
      state is AuthOrgMember ||
      state is AuthOrgUpdateSuccess;
}

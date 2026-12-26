import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';

enum SplashAuthDestination { auth, home, chooseOrg, noOrganization, verifyOrg }

/// Pure mapping from [AuthBloc] states to splash navigation targets.
SplashAuthDestination? splashAuthDestinationFor(AuthState state) {
  return switch (state) {
    AuthSessionNotFound() => SplashAuthDestination.auth,
    AuthSessionRestored() => SplashAuthDestination.home,
    AuthSuccess() => SplashAuthDestination.verifyOrg,
    AuthOrgAdminSuccess() => SplashAuthDestination.home,
    AuthNoOrganization() => SplashAuthDestination.noOrganization,
    AuthOrgSuccess() => SplashAuthDestination.chooseOrg,
    AuthOrgMember() => SplashAuthDestination.home,
    AuthFailure() || AuthOrgError() => SplashAuthDestination.auth,
    _ => null,
  };
}

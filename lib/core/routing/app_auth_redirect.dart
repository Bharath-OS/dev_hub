import 'package:dev_hub/core/routing/app_route_paths.dart';

/// Auth guard used by [GoRouter.redirect]. Pure for unit tests.
String? appAuthRedirect({
  required String matchedLocation,
  required bool isSignedIn,
  bool sessionReady = true,
}) {
  final path = matchedLocation.split('?').first;

  if (path == AppRoutePaths.splash) {
    return null;
  }

  if (!isSignedIn && AppRoutePaths.isProtectedPath(path)) {
    return AppRoutePaths.auth;
  }

  // Firebase can report a signed-in user before the profile write, ID token,
  // and organization check finish. Opening home at that moment starts
  // Firestore listeners that may never deliver a first snapshot. A cold start
  // avoids this because splash restores the session before home loads.
  if (isSignedIn && sessionReady && path == AppRoutePaths.auth) {
    return AppRoutePaths.homeWorkspaces;
  }

  return null;
}
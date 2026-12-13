import 'package:dev_hub/core/routing/app_route_paths.dart';

/// Auth guard used by [GoRouter.redirect]. Pure for unit tests.
String? appAuthRedirect({
  required String matchedLocation,
  required bool isSignedIn,
}) {
  final path = matchedLocation.split('?').first;

  if (path == AppRoutePaths.splash) {
    return null;
  }

  if (!isSignedIn && AppRoutePaths.isProtectedPath(path)) {
    return AppRoutePaths.auth;
  }

  if (isSignedIn && path == AppRoutePaths.auth) {
    return AppRoutePaths.homeWorkspaces;
  }

  return null;
}
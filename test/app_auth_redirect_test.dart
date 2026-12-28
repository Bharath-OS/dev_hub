import 'package:dev_hub/core/routing/app_auth_redirect.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('unsigned user on home redirects to auth', () {
    expect(
      appAuthRedirect(
        matchedLocation: AppRoutePaths.homeWorkspaces,
        isSignedIn: false,
      ),
      AppRoutePaths.auth,
    );
  });

  test('signed-in user on auth redirects to home once the session is ready', () {
    expect(
      appAuthRedirect(
        matchedLocation: AppRoutePaths.auth,
        isSignedIn: true,
        sessionReady: true,
      ),
      AppRoutePaths.homeWorkspaces,
    );
  });

  test('signed-in user stays on auth until the session can load data', () {
    expect(
      appAuthRedirect(
        matchedLocation: AppRoutePaths.auth,
        isSignedIn: true,
        sessionReady: false,
      ),
      isNull,
    );
  });

  test('splash is never redirected', () {
    expect(
      appAuthRedirect(
        matchedLocation: AppRoutePaths.splash,
        isSignedIn: false,
      ),
      isNull,
    );
  });

  test('workspace deep link requires auth', () {
    expect(
      appAuthRedirect(
        matchedLocation: '/workspaces/ws-1',
        isSignedIn: false,
      ),
      AppRoutePaths.auth,
    );
  });
}
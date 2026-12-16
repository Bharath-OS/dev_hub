import 'package:dev_hub/core/routing/app_auth_redirect.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('go_router redirect hook sends guests to auth route', (tester) async {
    var signedIn = false;
    final router = GoRouter(
      initialLocation: AppRoutePaths.homeWorkspaces,
      redirect: (context, state) => appAuthRedirect(
        matchedLocation: state.matchedLocation,
        isSignedIn: signedIn,
      ),
      routes: [
        GoRoute(
          path: AppRoutePaths.auth,
          builder: (_, _) => const Scaffold(body: Text('auth-screen')),
        ),
        GoRoute(
          path: AppRoutePaths.homeWorkspaces,
          builder: (_, _) => const Scaffold(body: Text('home-screen')),
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();

    expect(find.text('auth-screen'), findsOneWidget);
    expect(
      router.routeInformationProvider.value.uri.path,
      AppRoutePaths.auth,
    );

    router.dispose();
  });

  testWidgets('go_router redirect hook sends signed-in users to home', (tester) async {
    final router = GoRouter(
      initialLocation: AppRoutePaths.auth,
      redirect: (context, state) => appAuthRedirect(
        matchedLocation: state.matchedLocation,
        isSignedIn: true,
      ),
      routes: [
        GoRoute(
          path: AppRoutePaths.auth,
          builder: (_, _) => const Scaffold(body: Text('auth-screen')),
        ),
        GoRoute(
          path: AppRoutePaths.homeWorkspaces,
          builder: (_, _) => const Scaffold(body: Text('home-screen')),
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();

    expect(find.text('home-screen'), findsOneWidget);

    router.dispose();
  });
}
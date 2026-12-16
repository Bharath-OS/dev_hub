import 'package:dev_hub/core/routing/app_auth_redirect.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('go_router auth redirect and deep links', (tester) async {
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
        GoRoute(
          path: '/workspaces/:workspaceId',
          builder: (context, state) => Scaffold(
            body: Text('workspace:${state.pathParameters['workspaceId']}'),
          ),
        ),
        GoRoute(
          path: '/workspaces/:workspaceId/teams/:teamId/chat',
          builder: (context, state) => Scaffold(
            body: Text(
              'chat:${state.pathParameters['workspaceId']}:${state.pathParameters['teamId']}',
            ),
          ),
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();
    expect(find.text('auth-screen'), findsOneWidget);

    signedIn = true;
    router.go(AppRoutePaths.homeWorkspaces);
    await tester.pumpAndSettle();
    expect(find.text('home-screen'), findsOneWidget);

    const ws = 'ws-deep';
    const team = '7';
    router.go(AppRoutePaths.teamChat(workspaceId: ws, teamId: team));
    await tester.pumpAndSettle();
    expect(find.text('chat:$ws:$team'), findsOneWidget);

    router.go(AppRoutePaths.workspace(ws));
    await tester.pumpAndSettle();
    expect(find.text('workspace:$ws'), findsOneWidget);

    router.dispose();
  });
}
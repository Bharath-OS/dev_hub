import 'package:dev_hub/core/routing/app_auth_redirect.dart';
import 'package:dev_hub/core/routing/app_route_extras.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/core/routing/authenticated_user.dart';
import 'package:dev_hub/core/routing/main_shell.dart';
import 'package:dev_hub/core/routing/route_pages/task_detail_route_page.dart';
import 'package:dev_hub/core/routing/route_pages/team_chat_route_page.dart';
import 'package:dev_hub/core/routing/route_pages/team_info_route_page.dart';
import 'package:dev_hub/core/routing/route_pages/team_tasks_route_page.dart';
import 'package:dev_hub/core/routing/route_pages/workspace_info_route_page.dart';
import 'package:dev_hub/core/routing/route_pages/workspace_milestones_route_page.dart';
import 'package:dev_hub/core/routing/route_pages/workspace_stakeholders_route_page.dart';
import 'package:dev_hub/features/auth/presentation/pages/auth_screen.dart';
import 'package:dev_hub/features/auth/presentation/pages/choose_org_screen.dart';
import 'package:dev_hub/features/auth/presentation/pages/member_only_screen.dart';
import 'package:dev_hub/features/auth/presentation/pages/no_organization_screen.dart';
import 'package:dev_hub/features/auth/presentation/pages/splash_screen.dart';
import 'package:dev_hub/features/calls/presentation/screens/in_call_screen.dart';
import 'package:dev_hub/features/calls/presentation/screens/incoming_call_screen.dart';
import 'package:dev_hub/features/calls/presentation/screens/outgoing_call_screen.dart';
import 'package:dev_hub/features/media/screens/image_viewer_screen.dart';
import 'package:dev_hub/features/github_app/presentation/pages/github_app_connect_screen.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:dev_hub/features/subscription/presentation/screens/plan_comparison_screen.dart';
import 'package:dev_hub/features/subscription/presentation/screens/subscription_settings_screen.dart';
import 'package:dev_hub/features/workspace/presentation/workspace_detail_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

GoRouter createAppRouter({
  required GlobalKey<NavigatorState> rootNavigatorKey,
  required Listenable refreshListenable,
  bool Function()? isSignedIn,
  String initialLocation = AppRoutePaths.splash,
}) {
  bool signedIn() =>
      isSignedIn?.call() ?? FirebaseAuth.instance.currentUser != null;

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      return appAuthRedirect(
        matchedLocation: state.matchedLocation,
        isSignedIn: signedIn(),
      );
    },
    routes: [
      GoRoute(
        path: AppRoutePaths.splash,
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(path: AppRoutePaths.auth, builder: (_, _) => const AuthScreen()),
      GoRoute(
        path: AppRoutePaths.chooseOrg,
        builder: (context, state) {
          final user = _extraAs<ChooseOrgRouteExtra>(state)?.user;
          if (user == null) return const SplashScreen();
          return ChooseOrgScreen(user: user);
        },
      ),
      GoRoute(
        path: AppRoutePaths.noOrganization,
        builder: (context, state) {
          final user = _extraAs<NoOrganizationRouteExtra>(state)?.user;
          if (user == null) return const SplashScreen();
          return NoOrganizationScreen(user: user);
        },
      ),
      GoRoute(
        path: AppRoutePaths.memberOnly,
        builder: (context, state) {
          final extra = _extraAs<MemberOnlyRouteExtra>(state);
          if (extra == null) return const SplashScreen();
          return MemberOnlyScreen(
            user: extra.user,
            selectedOrg: extra.selectedOrg,
          );
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutePaths.homeWorkspaces,
                builder: (_, _) => const HomeWorkspacesTab(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutePaths.homeTasks,
                builder: (_, _) => const HomeTasksTab(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutePaths.homeCalls,
                builder: (_, _) => const HomeCallsTab(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutePaths.homeProfile,
                builder: (_, _) => const HomeProfileTab(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutePaths.subscriptionManage,
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const SubscriptionSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.subscriptionPlans,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final plan = state.extra is SubscriptionPlan
              ? state.extra! as SubscriptionPlan
              : SubscriptionPlan.free;
          return PlanComparisonScreen(currentPlan: plan);
        },
      ),
      GoRoute(
        path: '/workspaces/:workspaceId',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final workspaceId = state.pathParameters['workspaceId']!;
          final user = authenticatedUser(context);
          if (user == null) return const SizedBox.shrink();
          return WorkspaceDetailScreen(
            workspaceId: workspaceId,
            userId: user.githubId.toString(),
            gitHubUsername: user.githubUsername,
          );
        },
        routes: [
          GoRoute(
            path: 'info',
            parentNavigatorKey: rootNavigatorKey,
            builder: (_, _) => const WorkspaceInfoRoutePage(),
          ),
          GoRoute(
            path: 'milestones',
            parentNavigatorKey: rootNavigatorKey,
            builder: (_, _) => const WorkspaceMilestonesRoutePage(),
          ),
          GoRoute(
            path: 'stakeholders',
            parentNavigatorKey: rootNavigatorKey,
            builder: (_, _) => const WorkspaceStakeholdersRoutePage(),
          ),
          GoRoute(
            path: 'github-app',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) {
              final workspaceId = state.pathParameters['workspaceId']!;
              final setupAction = state.uri.queryParameters['setupAction'];
              final error = state.uri.queryParameters['error'];
              return GitHubAppConnectScreen(
                workspaceId: workspaceId,
                setupAction: setupAction,
                errorMessage: error,
              );
            },
          ),
          GoRoute(
            path: 'teams/:teamId/chat',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => TeamChatRoutePage(
              workspaceId: state.pathParameters['workspaceId']!,
              teamId: state.pathParameters['teamId']!,
            ),
          ),
          GoRoute(
            path: 'teams/:teamId/info',
            parentNavigatorKey: rootNavigatorKey,
            builder: (_, _) => const TeamInfoRoutePage(),
          ),
          GoRoute(
            path: 'teams/:teamId/tasks',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => TeamTasksRoutePage(
              workspaceId: state.pathParameters['workspaceId']!,
              teamId: state.pathParameters['teamId']!,
            ),
            routes: [
              GoRoute(
                path: ':taskId',
                parentNavigatorKey: rootNavigatorKey,
                builder: (context, state) => TaskDetailRoutePage(
                  workspaceId: state.pathParameters['workspaceId']!,
                  teamId: state.pathParameters['teamId']!,
                  taskId: state.pathParameters['taskId']!,
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutePaths.callOutgoing,
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) {
          final extra = _extraAs<CallRouteExtra>(state);
          if (extra == null) {
            return const MaterialPage(child: SizedBox.shrink());
          }
          return MaterialPage(
            child: OutgoingCallScreen(
              call: extra.call,
              localFirebaseUid: extra.localFirebaseUid,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutePaths.callIncoming,
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) {
          final extra = _extraAs<CallRouteExtra>(state);
          if (extra == null) {
            return const MaterialPage(child: SizedBox.shrink());
          }
          return MaterialPage(
            fullscreenDialog: true,
            child: IncomingCallScreen(
              call: extra.call,
              localFirebaseUid: extra.localFirebaseUid,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutePaths.callActive,
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) {
          final extra = _extraAs<CallRouteExtra>(state);
          if (extra == null) {
            return const MaterialPage(child: SizedBox.shrink());
          }
          return MaterialPage(
            child: InCallScreen(
              call: extra.call,
              localFirebaseUid: extra.localFirebaseUid,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutePaths.mediaImage,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final extra = _extraAs<ImageViewerRouteExtra>(state);
          final url = extra?.imageUrl ?? '';
          return ImageViewerScreen(imageUrl: url, heroTag: url);
        },
      ),
    ],
  );
}

T? _extraAs<T>(GoRouterState state) {
  final extra = state.extra;
  if (extra is T) return extra;
  return null;
}

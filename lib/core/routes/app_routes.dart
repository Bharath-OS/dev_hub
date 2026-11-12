import 'package:dev_hub/core/routes/route_names.dart';
import 'package:dev_hub/features/auth/presentation/pages/auth_screen.dart';
import 'package:dev_hub/features/auth/presentation/pages/splash_screen.dart';
import 'package:dev_hub/main_screen.dart';
import 'package:go_router/go_router.dart';

class AppRoutes {
  static GoRouter routes = GoRouter(
    routes: [
      GoRoute(
        path: RouteNames.splashScreen,
        builder: (context, state) => SplashScreen(),
      ),
      GoRoute(
        path:RouteNames.authenticationScreen,
        builder: (context, state) => AuthScreen()
      ),
      GoRoute(
          path:RouteNames.homeScreen,
          builder: (context, state) => MainClass()
      ),
    ],
  );
}

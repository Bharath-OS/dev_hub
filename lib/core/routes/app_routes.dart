import 'package:dev_hub/core/routing/app_router.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Legacy entry — prefer [createAppRouter].
@Deprecated('Use createAppRouter from package:dev_hub/core/routing/app_router.dart')
class AppRoutes {
  static GoRouter routes = createAppRouter(
    rootNavigatorKey: GlobalKey<NavigatorState>(),
    refreshListenable: Listenable.merge(const []),
    isSignedIn: () => false,
  );
}
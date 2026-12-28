import 'package:dev_hub/core/auth/auth_session_user.dart';
import 'package:dev_hub/core/routing/app_router.dart';
import 'package:dev_hub/core/routing/auth_session_refresh.dart';
import 'package:dev_hub/core/routing/router_scope.dart';
import 'package:dev_hub/core/constants/theme.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/auth/presentation/widgets/auth_session_bootstrap.dart';
import 'package:dev_hub/features/calls/presentation/widgets/incoming_call_host.dart';
import 'package:dev_hub/features/notifications/presentation/providers/notification_providers.dart';
import 'package:dev_hub/features/notifications/presentation/widgets/notification_host.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class AppRouterHost extends ConsumerStatefulWidget {
  const AppRouterHost({super.key});

  @override
  ConsumerState<AppRouterHost> createState() => _AppRouterHostState();
}

class _AppRouterHostState extends ConsumerState<AppRouterHost> {
  AuthSessionRefresh? _authRefresh;
  GoRouter? _router;

  @override
  void initState() {
    super.initState();
    _authRefresh = AuthSessionRefresh(context.read<AuthBloc>());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _router ??= createAppRouter(
      rootNavigatorKey: ref.read(rootNavigatorKeyProvider),
      refreshListenable: _authRefresh!,
      isSessionReady: () =>
          authSessionReadyForHome(context.read<AuthBloc>().state),
    );
  }

  @override
  void dispose() {
    _authRefresh?.dispose();
    _router?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = _router!;
    return RouterScope(
      router: router,
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        title: 'DevHub',
        theme: AppTheme.appTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system,
        routerConfig: router,
        builder: (context, child) => AuthSessionBootstrap(
          child: NotificationHost(
            child: IncomingCallHost(child: child ?? const SizedBox.shrink()),
          ),
        ),
      ),
    );
  }
}

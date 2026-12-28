import 'package:dev_hub/core/routing/router_scope.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/calls/domain/call_lifecycle.dart';
import 'package:dev_hub/features/calls/domain/call_user_messages.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/notifications/presentation/go_router_notification_route_dispatcher.dart';
import 'package:dev_hub/features/notifications/presentation/providers/notification_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Binds push notification routing after the user session is available.
class NotificationHost extends ConsumerStatefulWidget {
  final Widget child;

  const NotificationHost({super.key, required this.child});

  @override
  ConsumerState<NotificationHost> createState() => _NotificationHostState();
}

class _NotificationHostState extends ConsumerState<NotificationHost> {
  String? _boundUserId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeBindDispatcher();
  }

  void _maybeBindDispatcher() {
    AuthBloc authBloc;
    try {
      authBloc = context.read<AuthBloc>();
    } catch (_) {
      return;
    }
    final authState = authBloc.state;
    final user = switch (authState) {
      AuthSessionRestored(:final user) => user,
      AuthSuccess(:final user) => user,
      AuthOrgAdminSuccess(:final user) => user,
      AuthOrgSuccess(:final user) => user,
      AuthOrgMember(:final user) => user,
      AuthOrgUpdateSuccess(:final user) => user,
      _ => null,
    };

    if (user == null) return;
    final userId = user.id;
    if (_boundUserId == userId) return;
    _boundUserId = userId;

    final coordinator = ref.read(pushNotificationCoordinatorProvider);
    final occupation = ref.read(callUiOccupationProvider.notifier);
    final dispatcher = GoRouterNotificationRouteDispatcher(
      router: RouterScope.of(context),
      resolver: ref.read(notificationDeepLinkResolverProvider),
      firebaseUid: user.id,
      shouldSuppressIncoming: (callId) {
        final occupied = ref.read(callUiOccupationProvider);
        return CallLifecycle.shouldSuppressIncoming(
          alreadyInCallUi: occupied != null,
          presentedCallId: occupied,
          incomingCallId: callId,
        );
      },
      onIncomingCallClaimed: occupation.occupy,
      onIncomingCallClaimReleased: occupation.clearIf,
      onIncomingCallOpenFailed: (error) {
        debugPrint('Incoming push open failed (hidden raw): $error');
        if (!mounted) return;
        showAppError(
          context,
          error,
          message: CallUserMessages.pushOpenFailed,
        );
      },
      onIncomingCallMissing: () {
        if (!mounted) return;
        showAppSnackBar(
          context: context,
          message: CallUserMessages.callEnded,
          kind: AppSnackKind.info,
        );
      },
    );
    coordinator.bindDispatcher(dispatcher);
    coordinator.start();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
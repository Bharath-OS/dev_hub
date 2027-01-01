import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/routing/router_scope.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/calls/domain/call_lifecycle.dart';
import 'package:dev_hub/features/calls/domain/call_user_messages.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/notifications/domain/notification_route_intent.dart';
import 'package:dev_hub/features/notifications/presentation/go_router_notification_route_dispatcher.dart';
import 'package:dev_hub/features/notifications/presentation/providers/notification_providers.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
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
  bool _started = false;
  RemoteMessage? _bannerMessage;
  NotificationRouteIntent? _bannerIntent;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _startCoordinator();
    _syncSession();
  }

  void _startCoordinator() {
    if (_started) return;
    _started = true;
    final coordinator = ref.read(pushNotificationCoordinatorProvider);
    coordinator.onForegroundBanner = (message, intent) {
      if (!mounted) return;
      setState(() {
        _bannerMessage = message;
        _bannerIntent = intent;
      });
    };
    coordinator.start();
  }

  void _syncSession() {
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

    final coordinator = ref.read(pushNotificationCoordinatorProvider);
    if (user == null) {
      if (_boundUserId != null) {
        coordinator.unbindDispatcher();
        _boundUserId = null;
      }
      return;
    }
    final userId = user.id;
    if (_boundUserId == userId) return;
    _boundUserId = userId;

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
        showAppError(context, error, message: CallUserMessages.pushOpenFailed);
      },
      onIncomingCallMissing: () {
        if (!mounted) return;
        showAppSnackBar(
          context: context,
          message: CallUserMessages.callEnded,
          kind: AppSnackKind.info,
        );
      },
      onMissingTarget: (message) {
        if (!mounted) return;
        showAppSnackBar(
          context: context,
          message: message,
          kind: AppSnackKind.info,
        );
      },
    );
    coordinator.bindDispatcher(dispatcher);
  }

  Future<void> _openBanner() async {
    final intent = _bannerIntent;
    setState(() {
      _bannerMessage = null;
      _bannerIntent = null;
    });
    if (intent == null) return;
    await ref.read(pushNotificationCoordinatorProvider).dispatchIntent(intent);
  }

  @override
  Widget build(BuildContext context) {
    final banner = _bannerMessage;
    AuthBloc? authBloc;
    try {
      authBloc = context.read<AuthBloc>();
    } catch (_) {
      authBloc = null;
    }
    final stack = Stack(
      children: [
        widget.child,
        if (banner != null)
          Positioned(
            left: 12,
            right: 12,
            top: MediaQuery.paddingOf(context).top + 8,
            child: Material(
              key: const Key('foreground_notification_banner'),
              elevation: 4,
              color: AppColors.cardOf(context),
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: _openBanner,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              banner.notification?.title ?? 'Notification',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.headingOf(context),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if ((banner.notification?.body ?? '').isNotEmpty)
                              Text(
                                banner.notification!.body!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.caption.copyWith(
                                  color: AppColors.mutedOf(context),
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        // This banner sits in MaterialApp.builder, above the
                        // navigator Overlay, so a tooltip cannot be shown.
                        tooltip: null,
                        onPressed: () {
                          setState(() {
                            _bannerMessage = null;
                            _bannerIntent = null;
                          });
                        },
                        icon: const Icon(Icons.close, semanticLabel: 'Dismiss'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
    if (authBloc == null) return stack;
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) => _syncSession(),
      child: stack,
    );
  }
}

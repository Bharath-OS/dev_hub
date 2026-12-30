import 'dart:async';

import 'package:dev_hub/core/auth/auth_session_user.dart';
import 'package:dev_hub/core/routing/app_route_extras.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/core/routing/router_scope.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/calls/domain/call_lifecycle.dart';
import 'package:dev_hub/features/calls/domain/call_user_messages.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Listens for incoming ringing calls app-wide (not tied to a chat screen).
///
/// Must sit under [RouterScope] (above GoRouter's navigator is fine) and use
/// the scoped [GoRouter] — `context.push` fails here because there is no
/// GoRouter in this builder context.
class IncomingCallHost extends ConsumerStatefulWidget {
  final Widget child;

  const IncomingCallHost({super.key, required this.child});

  @override
  ConsumerState<IncomingCallHost> createState() => _IncomingCallHostState();
}

class _IncomingCallHostState extends ConsumerState<IncomingCallHost> {
  String? _presentedCallId;
  String? _activeUid;
  bool _listenErrorShown = false;
  StreamSubscription<AuthState>? _authSub;
  bool _authBound = false;

  String? _uidFrom(AuthState state) {
    // Keep listening through an organization refresh so it does not reset
    // the listener and repeat the error snackbar.
    return userFromAuthState(state)?.id;
  }

  void _onAuthUidChanged(String? uid) {
    if (uid == _activeUid) return;
    _activeUid = uid;
    _presentedCallId = null;
    _listenErrorShown = false;
  }

  void _bindAuth() {
    if (_authBound) return;
    _authBound = true;
    final bloc = context.read<AuthBloc>();
    _onAuthUidChanged(_uidFrom(bloc.state));
    _authSub = bloc.stream.listen((state) {
      final uid = _uidFrom(state);
      if (!mounted) return;
      if (uid == _activeUid) return;
      setState(() => _onAuthUidChanged(uid));
    });
  }

  void _present(TeamCallEntity call, String uid) {
    final occupied = ref.read(callUiOccupationProvider);
    if (CallLifecycle.shouldSuppressIncoming(
      alreadyInCallUi: occupied != null,
      presentedCallId: _presentedCallId ?? occupied,
      incomingCallId: call.id,
    )) {
      return;
    }
    _presentedCallId = call.id;
    // Occupy immediately so foreground push + host cannot double-open.
    ref.read(callUiOccupationProvider.notifier).occupy(call.id);
    final router = RouterScope.of(context);
    unawaited(
      router.push(
        AppRoutePaths.callIncoming,
        extra: CallRouteExtra(call: call, localFirebaseUid: uid),
      ),
    );
  }

  void _showListenError(String uid) {
    if (_listenErrorShown || !mounted) return;
    _listenErrorShown = true;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.showSnackBar(
      SnackBar(
        content: const Text(CallUserMessages.incomingListenFailed),
        // SnackBars with an action stay until dismissed unless persist is false.
        persist: false,
        duration: const Duration(seconds: 6),
        showCloseIcon: true,
        action: SnackBarAction(
          label: 'Retry',
          onPressed: () {
            _listenErrorShown = false;
            ref.invalidate(globalIncomingRingingCallsProvider(uid));
          },
        ),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    try {
      _bindAuth();
    } catch (_) {
      // AuthBloc may be absent in some tests — stay idle.
    }
  }

  @override
  void dispose() {
    unawaited(_authSub?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = _activeUid;
    if (uid != null) {
      ref.listen(globalIncomingRingingCallsProvider(uid), (prev, next) {
        // Riverpod retries a failed stream and keeps the value in a loading
        // state that still carries the error. AsyncValue.when treats that as
        // loading, so the snackbar has to key off hasError instead.
        if (next.hasError) {
          debugPrint('Incoming call listener error: ${next.error}');
          final stackTrace = next.stackTrace;
          if (stackTrace != null) {
            debugPrintStack(stackTrace: stackTrace);
          }
          // Once per session, or again after the user taps Retry. Each
          // automatic retry can emit data from the working query before the
          // other one fails, so data must not re-arm the snackbar.
          _showListenError(uid);
          return;
        }
        final ringing = next.asData?.value;
        if (ringing == null) return;
        if (ringing.isEmpty) return;
        _present(ringing.first, uid);
      });
    }

    return widget.child;
  }
}

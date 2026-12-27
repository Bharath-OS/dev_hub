import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/calls/domain/call_lifecycle.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/calls/presentation/services/team_call_starter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Listens for incoming ringing calls app-wide (not tied to a chat screen).
class IncomingCallHost extends ConsumerStatefulWidget {
  final Widget child;

  const IncomingCallHost({super.key, required this.child});

  @override
  ConsumerState<IncomingCallHost> createState() => _IncomingCallHostState();
}

class _IncomingCallHostState extends ConsumerState<IncomingCallHost> {
  String? _presentedCallId;

  String? _authUid() {
    try {
      final state = context.read<AuthBloc>().state;
      if (state is AuthenticatedState) return state.user.id;
    } catch (_) {}
    return null;
  }

  void _present(TeamCallEntity call, String uid) {
    final occupied = ref.read(callUiOccupationProvider);
    if (CallLifecycle.shouldSuppressIncoming(
      alreadyInCallUi: occupied != null,
      presentedCallId: _presentedCallId,
      incomingCallId: call.id,
    )) {
      return;
    }
    _presentedCallId = call.id;
    TeamCallStarter.openIncoming(
      context: context,
      call: call,
      localFirebaseUid: uid,
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = _authUid();
    if (uid != null) {
      ref.listen(globalIncomingRingingCallsProvider(uid), (prev, next) {
        next.when(
          data: (ringing) {
            if (ringing.isEmpty) return;
            _present(ringing.first, uid);
          },
          error: (error, stackTrace) {
            debugPrint('Incoming call listener error: $error');
            debugPrintStack(stackTrace: stackTrace);
          },
          loading: () {},
        );
      });
    }

    return widget.child;
  }
}

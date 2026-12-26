import 'package:dev_hub/core/auth/auth_session_user.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Ensures [AuthCheckSession] runs after a web reload on a deep-linked route.
class AuthSessionBootstrap extends StatefulWidget {
  const AuthSessionBootstrap({super.key, required this.child});

  final Widget child;

  @override
  State<AuthSessionBootstrap> createState() => _AuthSessionBootstrapState();
}

class _AuthSessionBootstrapState extends State<AuthSessionBootstrap> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeRestoreSession());
  }

  void _maybeRestoreSession() {
    if (!mounted) return;
    final bloc = context.read<AuthBloc>();
    final state = bloc.state;
    if (userFromAuthState(state) != null ||
        state is AuthSessionChecking ||
        state is AuthLoading) {
      return;
    }
    if (FirebaseAuth.instance.currentUser == null) return;
    bloc.add(AuthCheckSession());
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

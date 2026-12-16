import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter/foundation.dart';

/// Notifies [GoRouter] when auth session changes so redirects re-run.
class AuthSessionRefresh extends ChangeNotifier {
  AuthSessionRefresh(AuthBloc authBloc) {
    _subscription = authBloc.stream.listen((_) => notifyListeners());
  }

  late final dynamic _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
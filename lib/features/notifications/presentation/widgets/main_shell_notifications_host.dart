import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/notifications/domain/notification_preferences.dart';
import 'package:dev_hub/features/notifications/presentation/providers/notification_providers.dart';
import 'package:dev_hub/features/notifications/presentation/widgets/notification_entry_actions.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Main-shell AppBar action that opens notification preferences.
class MainShellNotificationsHost extends ConsumerStatefulWidget {
  const MainShellNotificationsHost({super.key});

  @override
  ConsumerState<MainShellNotificationsHost> createState() =>
      _MainShellNotificationsHostState();
}

class _MainShellNotificationsHostState
    extends ConsumerState<MainShellNotificationsHost> {
  NotificationPreferences _prefs = const NotificationPreferences();
  String? _userId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeLoad();
  }

  void _maybeLoad() {
    AuthBloc authBloc;
    try {
      authBloc = context.read<AuthBloc>();
    } catch (_) {
      return;
    }
    final user = switch (authBloc.state) {
      AuthenticatedState(:final user) => user,
      _ => null,
    };
    if (user == null) return;
    if (_userId == user.id) return;
    _userId = user.id;
    _load(user.id);
  }

  Future<void> _load(String userId) async {
    final prefs = await ref
        .read(notificationPreferencesRepositoryProvider)
        .load(userId);
    if (!mounted) return;
    setState(() => _prefs = prefs);
    ref
        .read(pushNotificationCoordinatorProvider)
        .updateForegroundPreferences(prefs);
  }

  Future<void> _open() async {
    final userId = _userId;
    if (userId == null) return;
    await showNotificationPreferencesSheet(
      context: context,
      userId: userId,
      initial: _prefs,
    );
    await _load(userId);
  }

  @override
  Widget build(BuildContext context) {
    if (_userId == null) return const SizedBox.shrink();
    return MainShellNotificationsEntryButton(
      pushEnabled: _prefs.pushEnabled,
      onOpenPreferences: _open,
    );
  }
}

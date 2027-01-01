import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/notifications/domain/notification_preferences.dart';
import 'package:dev_hub/features/notifications/presentation/providers/notification_providers.dart';
import 'package:dev_hub/features/notifications/presentation/screens/notification_inbox_screen.dart';
import 'package:dev_hub/features/notifications/presentation/widgets/notification_entry_actions.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Main-shell AppBar action that opens the notification inbox.
///
/// Always renders the bell so it stays discoverable on every shell tab and
/// viewport width — including while auth is still restoring after a reload.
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

  void _syncUser(AuthState state) {
    final user = state is AuthenticatedState ? state.user : null;
    if (user == null) {
      if (_userId != null) {
        setState(() => _userId = null);
      }
      return;
    }
    if (_userId == user.id) return;
    setState(() => _userId = user.id);
    _load(user.id);
  }

  Future<void> _load(String userId) async {
    final prefs = await ref
        .read(notificationPreferencesRepositoryProvider)
        .load(userId);
    if (!mounted || _userId != userId) return;
    setState(() => _prefs = prefs);
    ref
        .read(pushNotificationCoordinatorProvider)
        .updateForegroundPreferences(prefs);
  }

  Future<void> _open() async {
    final userId = _userId;
    if (userId == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NotificationInboxScreen(
          userId: userId,
          pushEnabled: _prefs.pushEnabled,
        ),
      ),
    );
    await _load(userId);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) => _syncUser(state),
      builder: (context, state) {
        // Cover the initial state: listener does not fire for the first value.
        final user = state is AuthenticatedState ? state.user : null;
        if (user != null && _userId != user.id) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _syncUser(context.read<AuthBloc>().state);
          });
        }

        final inbox = ref.watch(notificationInboxDatasourceProvider);
        final userId = _userId;
        if (userId == null) {
          return MainShellNotificationsEntryButton(
            pushEnabled: _prefs.pushEnabled,
            onOpenPreferences: null,
          );
        }

        return StreamBuilder<int>(
          stream: inbox.watchUnreadCount(userId),
          builder: (context, snapshot) {
            return MainShellNotificationsEntryButton(
              pushEnabled: _prefs.pushEnabled,
              unreadCount: snapshot.data ?? 0,
              onOpenPreferences: user != null ? _open : null,
            );
          },
        );
      },
    );
  }
}

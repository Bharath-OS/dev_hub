import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/features/notifications/domain/notification_preferences.dart';
import 'package:dev_hub/features/notifications/presentation/providers/notification_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Team-chat entry for mute / unmute of push notifications for that team.
class TeamNotificationsEntryButton extends StatelessWidget {
  static const entryKey = Key('entry-team-notifications');
  static const muteTooltip = 'Mute notifications';
  static const unmuteTooltip = 'Unmute notifications';

  final bool muted;
  final VoidCallback? onToggleMute;
  final Color? iconColor;

  const TeamNotificationsEntryButton({
    super.key,
    required this.muted,
    required this.onToggleMute,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final color = iconColor ?? AppColors.headingOf(context);
    return IconButton(
      key: entryKey,
      tooltip: muted ? unmuteTooltip : muteTooltip,
      icon: Icon(
        muted ? Icons.notifications_off_outlined : Icons.notifications_outlined,
        color: color,
        size: 22,
      ),
      onPressed: onToggleMute,
    );
  }
}

/// Main-shell entry that opens the notification inbox.
class MainShellNotificationsEntryButton extends StatelessWidget {
  static const entryKey = Key('entry-main-shell-notifications');
  static const tooltip = 'Notifications';

  final bool pushEnabled;
  final int unreadCount;
  final VoidCallback? onOpenPreferences;

  const MainShellNotificationsEntryButton({
    super.key,
    required this.pushEnabled,
    this.unreadCount = 0,
    this.onOpenPreferences,
  });

  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      pushEnabled
          ? Icons.notifications_outlined
          : Icons.notifications_off_outlined,
      color: AppColors.headingOf(context),
      size: 22,
    );
    return IconButton(
      key: entryKey,
      tooltip: tooltip,
      icon: unreadCount > 0
          ? Badge(
              label: Text(unreadCount > 99 ? '99+' : '$unreadCount'),
              child: icon,
            )
          : icon,
      onPressed: onOpenPreferences,
    );
  }
}

/// Bottom sheet for global push preference (existing notification capability).
Future<void> showNotificationPreferencesSheet({
  required BuildContext context,
  required String userId,
  required NotificationPreferences initial,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      return _NotificationPreferencesSheet(userId: userId, initial: initial);
    },
  );
}

class _NotificationPreferencesSheet extends ConsumerStatefulWidget {
  final String userId;
  final NotificationPreferences initial;

  const _NotificationPreferencesSheet({
    required this.userId,
    required this.initial,
  });

  @override
  ConsumerState<_NotificationPreferencesSheet> createState() =>
      _NotificationPreferencesSheetState();
}

class _NotificationPreferencesSheetState
    extends ConsumerState<_NotificationPreferencesSheet> {
  late bool _pushEnabled;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _pushEnabled = widget.initial.pushEnabled;
  }

  Future<void> _setPushEnabled(bool enabled) async {
    final previous = _pushEnabled;
    setState(() {
      _pushEnabled = enabled;
      _saving = true;
    });
    try {
      await ref
          .read(notificationPreferencesRepositoryProvider)
          .setPushEnabled(userId: widget.userId, enabled: enabled);
      ref
          .read(pushNotificationCoordinatorProvider)
          .updateForegroundPreferences(
            widget.initial.copyWith(pushEnabled: enabled),
          );
    } catch (e) {
      if (mounted) {
        // Offline / timeout: keep optimistic value; Firestore will sync
        // (same pattern as Profile notification preferences).
        if (!isOfflineSyncError(e)) {
          setState(() => _pushEnabled = previous);
        }
        showAppError(
          context,
          e,
          message: 'Could not update notification preferences',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Notification preferences',
              style: AppTextStyles.title.copyWith(
                color: AppColors.headingOf(context),
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Control whether DevHub can send you push notifications. '
              'Mute a single team from that team’s chat.',
              style: AppTextStyles.body.copyWith(
                color: AppColors.mutedOf(context),
              ),
            ),
            SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Push notifications',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.headingOf(context),
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                _pushEnabled ? 'On for this device' : 'Off for this device',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.mutedOf(context),
                ),
              ),
              value: _pushEnabled,
              onChanged: _saving ? null : _setPushEnabled,
            ),
          ],
        ),
      ),
    );
  }
}

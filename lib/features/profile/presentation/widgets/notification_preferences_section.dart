import 'package:dev_hub/core/auth/auth_session_user.dart';
import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/notifications/domain/notification_preferences.dart';
import 'package:dev_hub/features/notifications/presentation/providers/notification_providers.dart';
import 'package:dev_hub/features/notifications/presentation/widgets/notification_entry_actions.dart';
import 'package:dev_hub/features/profile/data/profile_push_preferences_providers.dart';
import 'package:dev_hub/features/profile/presentation/widgets/profile_tile_item.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';

class NotificationPreferencesSection extends ConsumerStatefulWidget {
  const NotificationPreferencesSection({super.key});

  @override
  ConsumerState<NotificationPreferencesSection> createState() =>
      _NotificationPreferencesSectionState();
}

class _NotificationPreferencesSectionState
    extends ConsumerState<NotificationPreferencesSection> {
  bool? _pushEnabled;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final user = userFromAuthState(context.read<AuthBloc>().state);
    if (user == null) {
      setState(() => _loading = false);
      return;
    }
    try {
      final store = ref.read(profilePushPrefsStoreProvider);
      final enabled = await store.loadPushEnabled(user.id);
      if (!mounted) return;
      setState(() {
        _pushEnabled = enabled;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showAppError(
        context,
        e,
        message: 'Could not load notification settings.',
      );
    }
  }

  Future<void> _onChanged(bool value) async {
    final user = userFromAuthState(context.read<AuthBloc>().state);
    if (user == null || _saving) return;

    setState(() {
      _pushEnabled = value;
      _saving = true;
    });

    try {
      await ref
          .read(profilePushPrefsStoreProvider)
          .savePushEnabled(user.id, enabled: value);
    } catch (e) {
      if (!mounted) return;
      // Offline / timeout: keep optimistic value; Firestore will sync.
      if (!isOfflineSyncError(e)) {
        setState(() => _pushEnabled = !value);
      }
      showAppError(
        context,
        e,
        message: 'Could not save notification preference.',
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _openSettings() async {
    final user = userFromAuthState(context.read<AuthBloc>().state);
    if (user == null) return;

    NotificationPreferences initial = NotificationPreferences(
      pushEnabled: _pushEnabled ?? true,
    );
    try {
      initial = await ref
          .read(notificationPreferencesRepositoryProvider)
          .load(user.id);
    } catch (_) {
      // Fall back to the in-memory push value already shown on Profile.
    }
    if (!mounted) return;

    await showNotificationPreferencesSheet(
      context: context,
      userId: user.id,
      initial: initial,
    );
    if (!mounted) return;
    await _load();
  }

  BoxDecoration _cardDecoration(BuildContext context) {
    return BoxDecoration(
      color: AppColors.cardOf(context),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.borderOf(context)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Settings',
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.headingOf(context),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          key: const ValueKey('profile-entry-settings'),
          decoration: _cardDecoration(context),
          child: ProfileTileItem(
            icon: Icons.settings_outlined,
            title: 'Settings',
            subtitle: 'Notifications and account preferences',
            onTap: _openSettings,
          ),
        ),
        SizedBox(height: 12),
        Container(
          key: ValueKey('profile-entry-push-notifications'),
          decoration: _cardDecoration(context),
          child: Material(
            color: AppColors.transparent,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: SwitchListTile(
              secondary: Icon(
                Icons.notifications_outlined,
                color: AppColors.accentOf(context),
              ),
              title: Text(
                'Push notifications',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.headingOf(context),
                ),
              ),
              subtitle: Text(
                'Workspace updates, mentions, and task activity',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.mutedOf(context),
                ),
              ),
              value: _pushEnabled ?? true,
              onChanged: _loading || _saving ? null : _onChanged,
              activeThumbColor: AppColors.onPrimaryFillOf(context),
              activeTrackColor: AppColors.primaryFillOf(context),
            ),
          ),
        ),
      ],
    );
  }
}

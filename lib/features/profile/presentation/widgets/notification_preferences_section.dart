import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/profile/data/firestore_profile_push_preferences_datasource.dart';
import 'package:dev_hub/features/profile/data/profile_push_preferences_store.dart';
import 'package:dev_hub/shared/presentation/widgets/snack_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';

final profilePushPrefsStoreProvider = Provider<ProfilePushPreferencesStore>(
  (ref) =>
      ProfilePushPreferencesStore(FirestoreProfilePushPreferencesDatasource()),
);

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
    final auth = context.read<AuthBloc>().state;
    if (auth is! AuthenticatedState) {
      setState(() => _loading = false);
      return;
    }
    try {
      final store = ref.read(profilePushPrefsStoreProvider);
      final enabled = await store.loadPushEnabled(auth.user.id);
      if (!mounted) return;
      setState(() {
        _pushEnabled = enabled;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      CustomSnackBar.show(
        context: context,
        message: 'Could not load notification settings.',
        color: AppColors.error,
      );
    }
  }

  Future<void> _onChanged(bool value) async {
    final auth = context.read<AuthBloc>().state;
    if (auth is! AuthenticatedState || _saving) return;

    setState(() {
      _pushEnabled = value;
      _saving = true;
    });

    try {
      await ref
          .read(profilePushPrefsStoreProvider)
          .savePushEnabled(auth.user.id, enabled: value);
    } catch (e) {
      if (!mounted) return;
      setState(() => _pushEnabled = !value);
      CustomSnackBar.show(
        context: context,
        message: 'Could not save notification preference.',
        color: AppColors.error,
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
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
          decoration: BoxDecoration(
            color: AppColors.cardOf(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderOf(context)),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.settings_outlined,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Settings',
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.headingOf(context),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Notifications and account preferences',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.mutedOf(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: AppColors.borderOf(context)),
              Material(
                color: AppColors.transparent,
                child: SwitchListTile(
                  secondary: const Icon(
                    Icons.notifications_outlined,
                    color: AppColors.primary,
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
                  activeThumbColor: AppColors.onPrimary,
                  activeTrackColor: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

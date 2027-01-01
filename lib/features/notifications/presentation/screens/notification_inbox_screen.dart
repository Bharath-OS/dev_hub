import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/notifications/data/user_notification_inbox_datasource.dart';
import 'package:dev_hub/features/notifications/domain/notification_payload_parser.dart';
import 'package:dev_hub/features/notifications/presentation/providers/notification_providers.dart';
import 'package:dev_hub/features/notifications/presentation/widgets/notification_entry_actions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class NotificationInboxScreen extends ConsumerWidget {
  const NotificationInboxScreen({
    super.key,
    required this.userId,
    required this.pushEnabled,
  });

  final String userId;
  final bool pushEnabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inbox = ref.watch(notificationInboxDatasourceProvider);
    return Scaffold(
      backgroundColor: AppColors.pageOf(context),
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            tooltip: 'Notification preferences',
            icon: const Icon(Icons.tune_rounded),
            onPressed: () {
              showNotificationPreferencesSheet(
                context: context,
                userId: userId,
                initial: ref
                    .read(pushNotificationCoordinatorProvider)
                    .foregroundPreferences,
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<List<InboxNotification>>(
        stream: inbox.watch(userId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load notifications.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snapshot.data!;
          if (items.isEmpty) {
            return Center(
              child: Text(
                'No notifications yet.',
                style: AppTextStyles.body.copyWith(
                  color: AppColors.mutedOf(context),
                ),
              ),
            );
          }
          return ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final item = items[index];
              return ListTile(
                title: Text(
                  item.title,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: item.read ? FontWeight.w500 : FontWeight.w700,
                    color: AppColors.headingOf(context),
                  ),
                ),
                subtitle: Text(item.body),
                trailing: item.read
                    ? null
                    : Icon(
                        Icons.circle,
                        size: 10,
                        color: AppColors.accentOf(context),
                      ),
                onTap: () async {
                  if (!item.read) {
                    await inbox.markRead(uid: userId, notificationId: item.id);
                  }
                  final intent = const NotificationPayloadParser().parse(
                    item.toPayload(),
                  );
                  if (intent == null || !context.mounted) return;
                  await ref
                      .read(pushNotificationCoordinatorProvider)
                      .dispatchIntent(intent);
                },
              );
            },
          );
        },
      ),
    );
  }
}

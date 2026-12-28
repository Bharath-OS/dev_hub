import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_announcement_entity.dart';
import 'package:dev_hub/features/workspace/presentation/providers/workspace_hub_providers.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_hub/create_announcement_sheet.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class WorkspaceAnnouncementsSection extends ConsumerWidget {
  final String workspaceId;
  final bool canManage;
  final String authorUid;
  final String authorName;

  const WorkspaceAnnouncementsSection({
    super.key,
    required this.workspaceId,
    required this.canManage,
    required this.authorUid,
    required this.authorName,
  });

  void _openCreate(BuildContext context) {
    CustomBottomSheet.show(
      context: context,
      child: CreateAnnouncementSheet(
        workspaceId: workspaceId,
        authorUid: authorUid,
        authorName: authorName,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(workspaceAnnouncementsProvider(workspaceId));
    final theme = Theme.of(context);
    final dateFormat = DateFormat.MMMd().add_jm();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Announcements',
                style: AppTextStyles.title.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
            if (canManage)
              TextButton.icon(
                onPressed: () => _openCreate(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Post'),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        async.when(
          loading: () => const _AnnouncementsLoading(),
          error: (error, _) => _AnnouncementsMessage(
            icon: Icons.error_outline_rounded,
            title: 'Couldn’t load announcements',
            message: failureMessage(
              error,
              fallback: 'Could not load announcements. Please try again.',
            ),
          ),
          data: (list) {
            if (list.isEmpty) {
              return _AnnouncementsMessage(
                icon: Icons.campaign_outlined,
                title: 'No announcements yet',
                message: canManage
                    ? 'Share release notes, deadlines, or workspace updates here.'
                    : 'Workspace admins can post updates for everyone.',
                action: canManage
                    ? TextButton.icon(
                        onPressed: () => _openCreate(context),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Create first announcement'),
                      )
                    : null,
              );
            }
            return Column(
              children: [
                for (var i = 0; i < list.length; i++)
                  _AnnouncementTile(
                    announcement: list[i],
                    dateFormat: dateFormat,
                    showDivider: i < list.length - 1,
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _AnnouncementTile extends StatelessWidget {
  final WorkspaceAnnouncementEntity announcement;
  final DateFormat dateFormat;
  final bool showDivider;

  const _AnnouncementTile({
    required this.announcement,
    required this.dateFormat,
    required this.showDivider,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      container: true,
      label: 'Announcement ${announcement.title}',
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: AppRadius.mdBorderRadius,
              border: Border.all(
                color: theme.colorScheme.outlineVariant,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (announcement.pinned)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Icon(
                          Icons.push_pin_rounded,
                          size: 16,
                          color: theme.colorScheme.tertiary,
                        ),
                      ),
                    Expanded(
                      child: Text(
                        announcement.title,
                        style: AppTextStyles.title.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  announcement.body,
                  style: AppTextStyles.body.copyWith(
                    fontSize: 14,
                    height: 1.4,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${announcement.createdByName} · ${dateFormat.format(announcement.createdAt)}',
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 12,
                    color: theme.colorScheme.outline,
                  ),
                ),
              ],
            ),
          ),
          if (showDivider) const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}

class _AnnouncementsLoading extends StatelessWidget {
  const _AnnouncementsLoading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _AnnouncementsMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const _AnnouncementsMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: AppRadius.mdBorderRadius,
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(icon, size: 32, color: theme.colorScheme.primary),
          const SizedBox(height: 10),
          Text(
            title,
            style: AppTextStyles.title.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: AppTextStyles.caption.copyWith(
              fontSize: 13,
              height: 1.4,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          if (action != null) ...[
            const SizedBox(height: 12),
            action!,
          ],
        ],
      ),
    );
  }
}
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

class ChatAppBar extends StatelessWidget implements PreferredSizeWidget {
  final TeamEntity? team;
  final String? teamTitle;
  final int? memberCount;
  final VoidCallback? onCallTap;
  final VoidCallback? onVideoTap;
  final VoidCallback? onInfoTap;
  final VoidCallback? onTasksTap;
  final VoidCallback? onKanbanTap;
  final bool chatNotificationsMuted;
  final VoidCallback? onToggleChatMute;
  final VoidCallback? onCallHistoryTap;
  final VoidCallback? onSearchTap;

  const ChatAppBar({
    super.key,
    this.team,
    this.teamTitle,
    this.memberCount,
    this.onCallTap,
    this.onVideoTap,
    this.onInfoTap,
    this.onTasksTap,
    this.onKanbanTap,
    this.chatNotificationsMuted = false,
    this.onToggleChatMute,
    this.onCallHistoryTap,
    this.onSearchTap,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 1);

  String _getAcronym(String name) {
    if (name.isEmpty) return '';
    final words = name.trim().split(RegExp(r'\s+'));
    if (words.length >= 2) {
      return '${words[0][0]}${words[1][0]}'.toUpperCase();
    } else if (name.length >= 2) {
      return name.substring(0, 2).toUpperCase();
    }
    return name.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final displayName = teamTitle ?? team?.name ?? 'Team';
    final acronym = _getAcronym(displayName);
    final count = memberCount ?? team?.memberCount ?? 0;

    final heading = AppColors.headingOf(context);
    final muted = AppColors.mutedOf(context);

    return AppBar(
      backgroundColor: AppColors.cardOf(context),
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: Icon(Icons.arrow_back, color: heading, size: 24),
        onPressed: () => context.pop(),
      ),
      leadingWidth: 44,
      titleSpacing: 0,
      title: GestureDetector(
        onTap: onInfoTap,
        behavior: HitTestBehavior.opaque,
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.chatTeamAvatarFill,
                shape: BoxShape.circle,
                image: team != null && team!.avatarUrl.isNotEmpty
                    ? DecorationImage(
                        image: NetworkImage(team!.avatarUrl),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              alignment: Alignment.center,
              child: team != null && team!.avatarUrl.isNotEmpty
                  ? null
                  : Text(
                      acronym,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.chatSenderLabel,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    displayName,
                    style: AppTextStyles.title.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: heading,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$count ${count == 1 ? 'member' : 'members'}',
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        if (onTasksTap != null)
          TextButton.icon(
            key: const Key('entry-team-tasks'),
            onPressed: onTasksTap,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: const Icon(Icons.assignment_outlined, size: 18),
            label: Text(
              'Tasks',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        if (onKanbanTap != null)
          TextButton.icon(
            key: const Key('entry-team-kanban'),
            onPressed: onKanbanTap,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: const Icon(Icons.view_kanban_rounded, size: 18),
            label: Text(
              'Kanban',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        // Phone Call Button
        IconButton(
          icon: Icon(Icons.call_outlined, color: heading, size: 22),
          onPressed:
              onCallTap ??
              () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Starting voice call...'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
        ),

        // Video Call Button
        IconButton(
          icon: Icon(Icons.videocam_outlined, color: heading, size: 24),
          onPressed:
              onVideoTap ??
              () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Starting video meeting...'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
        ),

        // More Options Popup Menu
        PopupMenuButton<String>(
          icon: Icon(Icons.more_vert, color: heading, size: 22),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          onSelected: (value) {
            if (value == 'info') {
              onInfoTap?.call();
            } else if (value == 'tasks') {
              onTasksTap?.call();
            } else if (value == 'kanban') {
              onKanbanTap?.call();
            } else if (value == 'search') {
              onSearchTap?.call();
            } else if (value == 'mute') {
              onToggleChatMute?.call();
            } else if (value == 'call_history') {
              onCallHistoryTap?.call();
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'info',
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 18),
                  SizedBox(width: 8),
                  Text('Team Details'),
                ],
              ),
            ),
            if (onTasksTap != null)
              const PopupMenuItem(
                value: 'tasks',
                child: Row(
                  children: [
                    Icon(Icons.assignment_outlined, size: 18),
                    SizedBox(width: 8),
                    Text('View Tasks'),
                  ],
                ),
              ),
            if (onKanbanTap != null)
              const PopupMenuItem(
                value: 'kanban',
                child: Row(
                  children: [
                    Icon(Icons.view_kanban_rounded, size: 18),
                    SizedBox(width: 8),
                    Text('Kanban board'),
                  ],
                ),
              ),
            const PopupMenuItem(
              value: 'search',
              child: Row(
                children: [
                  Icon(Icons.search, size: 18),
                  SizedBox(width: 8),
                  Text('Search in Chat'),
                ],
              ),
            ),
            if (onCallHistoryTap != null)
              const PopupMenuItem(
                value: 'call_history',
                child: Row(
                  children: [
                    Icon(Icons.history, size: 18),
                    SizedBox(width: 8),
                    Text('Call history'),
                  ],
                ),
              ),
            PopupMenuItem(
              value: 'mute',
              child: Row(
                children: [
                  Icon(
                    chatNotificationsMuted
                        ? Icons.notifications_active_outlined
                        : Icons.notifications_off_outlined,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    chatNotificationsMuted
                        ? 'Unmute notifications'
                        : 'Mute notifications',
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(width: 4),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: AppColors.borderOf(context)),
      ),
    );
  }
}

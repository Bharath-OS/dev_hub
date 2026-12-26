import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/calls/presentation/widgets/team_call_entry_actions.dart';
import 'package:dev_hub/features/notifications/presentation/widgets/notification_entry_actions.dart';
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

  static PopupMenuItem<String> _menuItem({
    required String value,
    required IconData icon,
    required String label,
  }) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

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
                color: const Color(0xFFDCE2F8),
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
                        color: const Color(0xFF3323CC),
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
        TeamCallEntryActions(
          iconColor: heading,
          onVoiceCall: onCallTap,
          onVideoCall: onVideoTap,
        ),
        PopupMenuButton<String>(
          icon: Icon(Icons.more_vert, color: heading, size: 22),
          tooltip: 'More team options',
          constraints: const BoxConstraints(minWidth: 220),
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
            _menuItem(
              value: 'info',
              icon: Icons.info_outline,
              label: 'Team Details',
            ),
            if (onTasksTap != null)
              _menuItem(
                value: 'tasks',
                icon: Icons.assignment_outlined,
                label: 'View Tasks',
              ),
            if (onKanbanTap != null)
              _menuItem(
                value: 'kanban',
                icon: Icons.view_kanban_rounded,
                label: 'Kanban board',
              ),
            _menuItem(
              value: 'search',
              icon: Icons.search,
              label: 'Search in Chat',
            ),
            if (onCallHistoryTap != null)
              _menuItem(
                value: 'call_history',
                icon: Icons.history,
                label: 'Call history',
              ),
            if (onToggleChatMute != null)
              _menuItem(
                value: 'mute',
                icon: chatNotificationsMuted
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_off_outlined,
                label: chatNotificationsMuted
                    ? TeamNotificationsEntryButton.unmuteTooltip
                    : TeamNotificationsEntryButton.muteTooltip,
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

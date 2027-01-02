import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/core/utils/entity_initials.dart';
import 'package:dev_hub/features/calls/presentation/widgets/team_call_entry_actions.dart';
import 'package:dev_hub/features/notifications/presentation/widgets/notification_entry_actions.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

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
  final bool showCallActions;
  final String infoMenuLabel;
  final String? backWorkspaceId;
  final String menuTooltip;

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
    this.showCallActions = true,
    this.infoMenuLabel = 'Team Details',
    this.backWorkspaceId,
    this.menuTooltip = 'More team options',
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
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }

  String _getAcronym(String name) => entityInitials(name, fallback: '');

  /// Below this width, Tasks/Kanban move into the ⋮ menu so the title can show.
  static const double compactActionsBreakpoint = 600;

  @override
  Widget build(BuildContext context) {
    final displayName = teamTitle ?? team?.name ?? 'Team';
    final acronym = _getAcronym(displayName);
    final count = memberCount ?? team?.memberCount ?? 0;
    final width = MediaQuery.sizeOf(context).width;
    final compactActions = width < compactActionsBreakpoint;

    final heading = AppColors.headingOf(context);
    final muted = AppColors.mutedOf(context);

    return AppBar(
      backgroundColor: AppColors.cardOf(context),
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: Icon(Icons.arrow_back, color: heading, size: 24),
        onPressed: () {
          final workspaceId = team?.workspaceId ?? backWorkspaceId;
          context.popOrGo(
            workspaceId == null || workspaceId.isEmpty
                ? AppRoutePaths.homeWorkspaces
                : AppRoutePaths.workspace(workspaceId),
          );
        },
      ),
      leadingWidth: 40,
      titleSpacing: 0,
      title: GestureDetector(
        onTap: onInfoTap,
        behavior: HitTestBehavior.opaque,
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.pillOf(context),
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
                        color: AppColors.accentOf(context),
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    key: const Key('chat-app-bar-title'),
                    displayName,
                    style: AppTextStyles.title.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: heading,
                    ),
                    maxLines: 1,
                    softWrap: false,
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        if (!compactActions && onTasksTap != null)
          TextButton.icon(
            key: Key('entry-team-tasks'),
            onPressed: onTasksTap,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.accentOf(context),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: Icon(Icons.assignment_outlined, size: 18),
            label: Text(
              'Tasks',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.accentOf(context),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        if (!compactActions && onKanbanTap != null)
          TextButton.icon(
            key: Key('entry-team-kanban'),
            onPressed: onKanbanTap,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.accentOf(context),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: Icon(Icons.view_kanban_rounded, size: 18),
            label: Text(
              'Kanban',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.accentOf(context),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        if (showCallActions)
          TeamCallEntryActions(
            iconColor: heading,
            onVoiceCall: onCallTap,
            onVideoCall: onVideoTap,
          ),
        PopupMenuButton<String>(
          icon: Icon(Icons.more_vert, color: heading, size: 22),
          tooltip: menuTooltip,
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
              label: infoMenuLabel,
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
            if (onSearchTap != null)
              _menuItem(
                value: 'search',
                icon: Icons.search,
                label: 'Search in Chat',
              ),
            if (onCallHistoryTap != null && !kIsWeb)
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
        SizedBox(width: 4),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: AppColors.borderOf(context)),
      ),
    );
  }
}

import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/membership/presentation/member%20invitation/pages/invite_member_sheet.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:flutter/material.dart';

/// WhatsApp-style group info for a team. Call / video / search are console stubs.
class TeamInfoScreen extends StatelessWidget {
  final TeamEntity team;
  final WorkspaceEntity workspace;

  const TeamInfoScreen({
    super.key,
    required this.team,
    required this.workspace,
  });

  String _acronym(String name) {
    if (name.trim().isEmpty) return 'T';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  void _logStub(String action) {
    debugPrint('[TeamInfo] $action');
  }

  void _openInvite(BuildContext context) {
    CustomBottomSheet.show(
      context: context,
      child: InviteMemberSheet(workspace: workspace),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = team.name.isNotEmpty ? team.name : 'Team';
    final memberCount = team.memberCount;
    final color = Color(
      (name.hashCode & 0x00FFFFFF) | 0xFF000000,
    ).withValues(alpha: 0.85);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: AppColors.headingTextColor),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Team info',
          style: AppTextStyles.title.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.headingTextColor,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        children: [
          const SizedBox(height: AppSpacing.lg),
          Center(
            child: CircleAvatar(
              radius: 56,
              backgroundColor: color,
              backgroundImage:
                  team.avatarUrl.isNotEmpty ? NetworkImage(team.avatarUrl) : null,
              child: team.avatarUrl.isEmpty
                  ? Text(
                      _acronym(name),
                      style: AppTextStyles.heading.copyWith(
                        color: AppColors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: Text(
              name,
              style: AppTextStyles.heading.copyWith(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.headingTextColor,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              'Team · $memberCount ${memberCount == 1 ? 'member' : 'members'}',
              style: AppTextStyles.caption.copyWith(
                fontSize: 14,
                color: AppColors.surfaceTint,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _ActionButton(
                  icon: Icons.call_outlined,
                  label: 'Audio',
                  onTap: () => _logStub('start audio calling'),
                ),
                _ActionButton(
                  icon: Icons.videocam_outlined,
                  label: 'Video',
                  onTap: () => _logStub('start video calling'),
                ),
                _ActionButton(
                  icon: Icons.person_add_alt_1_outlined,
                  label: 'Add',
                  onTap: () => _openInvite(context),
                ),
                _ActionButton(
                  icon: Icons.search,
                  label: 'Search',
                  onTap: () => _logStub('search in chat'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: AppRadius.mdBorderRadius,
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Linked repository',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.mutedTextColor,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  team.githubRepoFullName.isNotEmpty
                      ? team.githubRepoFullName
                      : workspace.repositoryName,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w500,
                    color: AppColors.headingTextColor,
                  ),
                ),
                if (team.description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    team.description,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.mutedTextColor,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(
              'Media, links and docs',
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
            trailing: Text(
              '0',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.mutedTextColor,
              ),
            ),
            onTap: () => _logStub('open media gallery'),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.group_outlined),
            title: Text(
              '$memberCount members',
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _logStub('open members list'),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border),
                color: AppColors.white,
              ),
              child: Icon(icon, color: AppColors.surfaceTint, size: 22),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: AppTextStyles.caption.copyWith(
                fontSize: 12,
                color: AppColors.surfaceTint,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

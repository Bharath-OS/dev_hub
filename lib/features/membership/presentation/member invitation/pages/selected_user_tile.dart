import 'package:material_ui/material_ui.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/constants/app_text_styles.dart';
import '../../../../../core/constants/repo_roles.dart';
import '../../../domain/entity/invited_user_entity.dart';

/// Selected User Tile Widget with Role Dropdown
class SelectedUserTile extends StatelessWidget {
  final InvitedUserEntity user;
  final Function(RepoRoles?) onRoleChanged;
  final VoidCallback onRemove;

  const SelectedUserTile({
    super.key,
    required this.user,
    required this.onRoleChanged,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: AppRadius.mdBorderRadius,
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundImage: user.avatarUrl.isEmpty
                ? null
                : NetworkImage(user.avatarUrl),
            backgroundColor: AppColors.pageOf(context),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  user.username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.headingOf(context),
                  ),
                ),
                Text(
                  user.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.mutedOf(context),
                  ),
                ),
              ],
            ),
          ),
          // Role Dropdown Chip
          Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.cardOf(context),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.accentOf(context)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<RepoRoles>(
                value: user.role,
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: AppColors.accentOf(context),
                ),
                isDense: true,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.accentOf(context),
                  fontWeight: FontWeight.w600,
                ),
                onChanged: onRoleChanged,
                items: <RepoRoles>[RepoRoles.developer, RepoRoles.teamLead]
                    .map<DropdownMenuItem<RepoRoles>>((RepoRoles role) {
                      return DropdownMenuItem<RepoRoles>(
                        value: role,
                        child: Text(
                          role.label,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.accentOf(context),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    })
                    .toList(),
              ),
            ),
          ),
          SizedBox(width: AppSpacing.xs),
          IconButton(
            onPressed: onRemove,
            icon: Icon(
              Icons.close_rounded,
              size: 20,
              color: AppColors.mutedOf(context),
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            splashRadius: 18,
          ),
        ],
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import '../../../domain/entities/user_entity.dart';

class OrgDropdownSelector extends StatelessWidget {
  final List<GitHubOrgInfo> organizations;
  final GitHubOrgInfo? selectedOrg;
  final ValueChanged<GitHubOrgInfo?> onChanged;

  const OrgDropdownSelector({
    super.key,
    required this.organizations,
    required this.selectedOrg,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<GitHubOrgInfo>(
      initialValue: selectedOrg,
      onChanged: onChanged,
      isExpanded: true,
      isDense: false,
      itemHeight:
          80, // This height will now be respected because isDense is false
      icon: Icon(
        Icons.keyboard_arrow_down_rounded,
        color: AppColors.mutedOf(context),
        size: 24,
      ),
      dropdownColor: AppColors.cardOf(context),
      decoration: InputDecoration(
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        filled: true,
        fillColor: AppColors.fieldOf(context),
        hintText: 'Select an organization',
        hintStyle: AppTextStyles.body.copyWith(color: AppColors.mutedOf(context)),
        border: OutlineInputBorder(
          borderRadius: AppRadius.mdBorderRadius,
          borderSide: BorderSide(color: AppColors.borderOf(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdBorderRadius,
          borderSide: BorderSide(color: AppColors.borderOf(context)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdBorderRadius,
          borderSide: BorderSide(color: AppColors.accentOf(context), width: 1.5),
        ),
      ),
      selectedItemBuilder: (BuildContext context) {
        return organizations.map<Widget>((GitHubOrgInfo org) {
          return SizedBox(
            height: 100,
            // alignment: Alignment.center,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Avatar
                Container(
                  width: 40,
                  height: 40,
                  padding: const EdgeInsets.all(2.0),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.borderOf(context), width: 1),
                  ),
                  child: ClipOval(
                    child: Image.network(
                      org.avatarUrl,
                      width: 36,
                      height: 36,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.business_rounded,
                        size: 20,
                        color: AppColors.mutedOf(context),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),

                // Name & Description (Role & Status)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        org.login,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.headingOf(context),
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Role: ${org.role ?? 'Member'} · Status: ${org.state ?? 'active'}',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.mutedOf(context),
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),

                // Badge (e.g. ADMIN)
                if (org.role != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs / 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.pageOf(context),
                      borderRadius: AppRadius.smBorderRadius,
                    ),
                    child: Text(
                      org.role!.toUpperCase(),
                      style: AppTextStyles.overline.copyWith(
                        color: AppColors.accentOf(context),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        }).toList();
      },
      items: organizations.map<DropdownMenuItem<GitHubOrgInfo>>((
        GitHubOrgInfo org,
      ) {
        return DropdownMenuItem<GitHubOrgInfo>(
          value: org,
          child: Container(
            height: 150,
            padding: const EdgeInsets.symmetric(vertical: 4.0),
            child: Row(
              children: [
                // Avatar
                Container(
                  width: 40,
                  height: 40,
                  padding: const EdgeInsets.all(2.0),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.borderOf(context), width: 1),
                  ),
                  child: ClipOval(
                    child: Image.network(
                      org.avatarUrl,
                      width: 36,
                      height: 36,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.business_rounded,
                        size: 20,
                        color: AppColors.mutedOf(context),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: AppSpacing.md),

                // Name & details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        org.login,
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.headingOf(context),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Role: ${org.role ?? 'Member'} · Status: ${org.state ?? 'active'}',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.mutedOf(context),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),

                // Role Badge
                if (org.role != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs / 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.pageOf(context),
                      borderRadius: AppRadius.smBorderRadius,
                    ),
                    child: Text(
                      org.role!.toUpperCase(),
                      style: AppTextStyles.overline.copyWith(
                        color: AppColors.accentOf(context),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

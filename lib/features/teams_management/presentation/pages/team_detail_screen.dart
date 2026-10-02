import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:flutter/material.dart';

class TeamDetailScreen extends StatelessWidget {
  final TeamEntity team;

  const TeamDetailScreen({super.key, required this.team});

  @override
  Widget build(BuildContext context) {
    final teamColor = Color(
      (team.name.hashCode & 0x00FFFFFF) | 0xFF000000,
    ).withValues(alpha: 0.85);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          team.name,
          style: AppTextStyles.title.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.headingTextColor,
          ),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: teamColor,
                borderRadius: AppRadius.mdBorderRadius,
              ),
              alignment: Alignment.center,
              child: Text(
                team.name.length >= 2
                    ? team.name.substring(0, 2).toUpperCase()
                    : team.name.toUpperCase(),
                style: AppTextStyles.title.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              team.name,
              style: AppTextStyles.title.copyWith(
                color: AppColors.headingTextColor,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${team.memberCount} Members',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.mutedTextColor,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Team details coming soon',
              style: AppTextStyles.body.copyWith(
                color: AppColors.mutedTextColor,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
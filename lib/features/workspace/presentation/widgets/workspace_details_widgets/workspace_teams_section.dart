import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:flutter/material.dart';

class WorkspaceTeamsSection extends StatelessWidget {
  final VoidCallback? onViewAll;

  const WorkspaceTeamsSection({
    super.key,
    this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    final teams = [
      const _TeamData(
        acronym: 'FE',
        name: 'Frontend',
        memberCount: 8,
        completedTasks: 14,
        totalTasks: 20,
        color: Color(0xFF3525CD),
        backgroundColor: Color(0xFFEEECFE),
        extraMemberCount: 3,
      ),
      const _TeamData(
        acronym: 'BE',
        name: 'Backend',
        memberCount: 6,
        completedTasks: 9,
        totalTasks: 15,
        color: Color(0xFFE05300),
        backgroundColor: Color(0xFFFFF1EB),
        extraMemberCount: 1,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Teams',
              style: AppTextStyles.title.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.headingTextColor,
              ),
            ),
            GestureDetector(
              onTap: onViewAll,
              child: Text(
                'View All',
                style: AppTextStyles.caption.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.surfaceTint,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),

        // Grid of Team cards
        GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemCount: teams.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: AppSpacing.sm + 4,
            mainAxisSpacing: AppSpacing.sm + 4,
            childAspectRatio: 1.05,
          ),
          itemBuilder: (context, index) => _TeamCard(team: teams[index]),
        ),
      ],
    );
  }
}

class _TeamData {
  final String acronym;
  final String name;
  final int memberCount;
  final int completedTasks;
  final int totalTasks;
  final Color color;
  final Color backgroundColor;
  final int extraMemberCount;

  const _TeamData({
    required this.acronym,
    required this.name,
    required this.memberCount,
    required this.completedTasks,
    required this.totalTasks,
    required this.color,
    required this.backgroundColor,
    required this.extraMemberCount,
  });
}

class _TeamCard extends StatelessWidget {
  final _TeamData team;

  const _TeamCard({required this.team});

  @override
  Widget build(BuildContext context) {
    final taskProgress = team.totalTasks > 0 ? team.completedTasks / team.totalTasks : 0.0;
    final percentInt = (taskProgress * 100).toInt();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppRadius.mdBorderRadius,
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Header: Acronym Badge & Name
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: team.backgroundColor,
                  borderRadius: AppRadius.smBorderRadius,
                ),
                alignment: Alignment.center,
                child: Text(
                  team.acronym,
                  style: AppTextStyles.caption.copyWith(
                    color: team.color,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      team.name,
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.headingTextColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${team.memberCount} Members',
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 11,
                        color: AppColors.mutedTextColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Task progress
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${team.completedTasks}/${team.totalTasks} Tasks',
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.mutedTextColor,
                    ),
                  ),
                  Text(
                    '$percentInt%',
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.headingTextColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: taskProgress,
                  minHeight: 5,
                  backgroundColor: AppColors.outlineVariant.withValues(alpha: 0.5),
                  valueColor: AlwaysStoppedAnimation<Color>(team.color),
                ),
              ),
            ],
          ),

          // Member Avatar Stack
          Row(
            children: [
              SizedBox(
                height: 24,
                width: 60,
                child: Stack(
                  children: List.generate(3, (i) {
                    return Positioned(
                      left: i * 16.0,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.blueGrey[(i + 3) * 100],
                          border: Border.all(color: AppColors.white, width: 1.5),
                        ),
                        child: Icon(
                          Icons.person,
                          size: 14,
                          color: AppColors.white,
                        ),
                      ),
                    );
                  }),
                ),
              ),
              if (team.extraMemberCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '+${team.extraMemberCount}',
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppColors.mutedTextColor,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:material_ui/material_ui.dart';

/// Picks a team when a workspace-level action needs team context.
class TeamPickerSheet extends StatelessWidget {
  final List<TeamEntity> teams;
  final String title;

  const TeamPickerSheet({
    super.key,
    required this.teams,
    this.title = 'Choose a team',
  });

  static Future<TeamEntity?> show(
    BuildContext context, {
    required List<TeamEntity> teams,
    String title = 'Choose a team',
  }) {
    if (teams.length == 1) {
      return Future.value(teams.first);
    }
    return showModalBottomSheet<TeamEntity>(
      context: context,
      showDragHandle: true,
      builder: (_) => TeamPickerSheet(teams: teams, title: title),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: AppTextStyles.title.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            for (var i = 0; i < teams.length; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(teams[i].name),
                subtitle: Text(
                  '${teams[i].memberCount} members',
                  style: AppTextStyles.caption,
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).pop(teams[i]),
              ),
          ],
        ),
      ),
    );
  }
}
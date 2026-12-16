import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:material_ui/material_ui.dart';

class TeamCallPeerPickerSheet extends StatelessWidget {
  final List<MemberEntity> members;
  final String currentGithubUsername;
  final String title;

  const TeamCallPeerPickerSheet({
    super.key,
    required this.members,
    required this.currentGithubUsername,
    this.title = 'Call teammate',
  });

  static Future<MemberEntity?> show(
    BuildContext context, {
    required List<MemberEntity> members,
    required String currentGithubUsername,
    required String title,
  }) {
    final peers = members
        .where(
          (m) =>
              m.githubUsername.toLowerCase() !=
              currentGithubUsername.toLowerCase(),
        )
        .toList();
    return showModalBottomSheet<MemberEntity>(
      context: context,
      showDragHandle: true,
      builder: (_) => TeamCallPeerPickerSheet(
        members: peers,
        currentGithubUsername: currentGithubUsername,
        title: title,
      ),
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
            if (members.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'No other members in this team yet.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.caption.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              for (final member in members)
                ListTile(
                  leading: CircleAvatar(
                    child: Text(
                      member.memberName.isNotEmpty
                          ? member.memberName[0].toUpperCase()
                          : '?',
                    ),
                  ),
                  title: Text(member.memberName),
                  subtitle: Text(
                    member.githubUsername,
                    style: AppTextStyles.caption,
                  ),
                  onTap: () => Navigator.of(context).pop(member),
                ),
          ],
        ),
      ),
    );
  }
}
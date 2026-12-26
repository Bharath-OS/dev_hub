import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/core/routing/authenticated_user.dart';
import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';
import 'package:dev_hub/features/stakeholders/presentation/providers/stakeholders_providers.dart';
import 'package:dev_hub/features/stakeholders/presentation/widgets/invite_stakeholders_sheet.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Embed on the workspace hub/overview for ≤2-tap invite (Invite → sheet).
///
/// Wire from `workspace/` by placing this card in the stakeholders section.
class WorkspaceStakeholdersQuickEntry extends ConsumerWidget {
  final WorkspaceEntity workspace;

  const WorkspaceStakeholdersQuickEntry({super.key, required this.workspace});

  bool _isAdmin(BuildContext context) {
    final user = authenticatedUser(context);
    if (user == null) return false;
    return AccessControl.isWorkspaceAdmin(
      workspace: workspace,
      githubId: user.githubId.toString(),
    );
  }

  Future<void> _openInvite(BuildContext context, WidgetRef ref) async {
    final user = authenticatedUser(context);
    if (user == null) return;
    final sent = await CustomBottomSheet.show<bool>(
      context: context,
      child: InviteStakeholdersSheet(
        workspaceId: workspace.id,
        workspaceName: workspace.name,
        invitedByUid: user.id,
        invitedByDisplayName: user.displayName.isNotEmpty
            ? user.displayName
            : user.githubUsername,
        inviterEmail: user.email,
      ),
    );
    if (sent == true && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Invitation emails queued')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!_isAdmin(context)) return const SizedBox.shrink();

    final asyncStakeholders = ref.watch(
      workspaceStakeholdersProvider(workspace.id),
    );

    return Card(
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      color: AppColors.white,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stacked = constraints.maxWidth < 400;
            final pendingCount = asyncStakeholders.maybeWhen(
              data: (list) => list
                  .where((s) => s.status == StakeholderStatus.pending)
                  .length,
              orElse: () => null,
            );
            final subtitle = pendingCount == null
                ? 'Email read-only report access to external stakeholders.'
                : pendingCount == 0
                ? 'No pending invites — add stakeholders by email.'
                : '$pendingCount pending invite${pendingCount == 1 ? '' : 's'}';

            final inviteButton = FilledButton.tonalIcon(
              onPressed: () => _openInvite(context, ref),
              icon: const Icon(Icons.mail_outline_rounded, size: 20),
              label: const Text('Invite'),
            );
            final manageButton = TextButton(
              onPressed: () => context.openWorkspaceStakeholders(workspace),
              child: const Text('View all'),
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Stakeholders',
                  style: AppTextStyles.heading.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.mutedTextColor,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (stacked)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [inviteButton, manageButton],
                  )
                else
                  Row(
                    children: [
                      inviteButton,
                      const SizedBox(width: AppSpacing.sm),
                      manageButton,
                    ],
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

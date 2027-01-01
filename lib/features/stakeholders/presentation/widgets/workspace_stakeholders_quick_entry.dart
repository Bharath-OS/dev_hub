import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/core/routing/authenticated_user.dart';
import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';
import 'package:dev_hub/features/stakeholders/presentation/providers/stakeholders_providers.dart';
import 'package:dev_hub/features/stakeholders/presentation/stakeholder_invite_gate.dart';
import 'package:dev_hub/features/stakeholders/presentation/widgets/invite_stakeholders_sheet.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Workspace overview entry: labeled invite + list/status actions for admins.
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
    List<StakeholderEntity> existing;
    try {
      existing = await ref.read(
        workspaceStakeholdersProvider(workspace.id).future,
      );
    } catch (_) {
      existing = const [];
    }
    if (!context.mounted) return;
    final plan = await ensureStakeholderInviteAllowed(
      context: context,
      ref: ref,
      uid: user.id,
      existing: existing,
      additionalCount: 1,
      fallbackSubscription: user.subscription,
    );
    if (plan == null || !context.mounted) return;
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

    return Material(
      color: AppColors.cardOf(context),
      borderRadius: AppRadius.mdBorderRadius,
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
                ? 'Invite external people by email, or open the list to see pending, accepted, and rejected status.'
                : pendingCount == 0
                ? 'No pending invites. Invite someone, or open the list to review stakeholder status.'
                : '$pendingCount pending invite${pendingCount == 1 ? '' : 's'} — open the list to review status.';

            final inviteButton = FilledButton.tonalIcon(
              key: const Key('stakeholder-entry-invite'),
              onPressed: () => _openInvite(context, ref),
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 20),
              label: Text(
                'Invite stakeholder',
                style: AppTextStyles.bodyMedium,
              ),
            );
            final listButton = OutlinedButton.icon(
              key: const Key('stakeholder-entry-list'),
              onPressed: () => context.openWorkspaceStakeholders(workspace),
              icon: const Icon(Icons.people_outline_rounded, size: 20),
              label: Text(
                'Stakeholder list & status',
                style: AppTextStyles.bodyMedium,
              ),
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.handshake_outlined,
                      color: Theme.of(context).colorScheme.primary,
                      size: 22,
                    ),
                    SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Stakeholders',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.headingOf(context),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.mutedOf(context),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (stacked)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      inviteButton,
                      const SizedBox(height: AppSpacing.sm),
                      listButton,
                    ],
                  )
                else
                  Row(
                    children: [
                      Expanded(child: inviteButton),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(child: listButton),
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

import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/routing/authenticated_user.dart';
import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_invite_delivery.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_resend_policy.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_list_filter.dart';
import 'package:dev_hub/features/stakeholders/presentation/providers/stakeholders_providers.dart';
import 'package:dev_hub/features/stakeholders/presentation/stakeholder_mutation_errors.dart';
import 'package:dev_hub/features/stakeholders/presentation/widgets/invite_stakeholders_sheet.dart';
import 'package:dev_hub/features/stakeholders/presentation/widgets/stakeholder_delivery_status_chip.dart';
import 'package:dev_hub/features/stakeholders/presentation/widgets/stakeholder_tab_empty_state.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class WorkspaceStakeholdersScreen extends ConsumerStatefulWidget {
  final WorkspaceEntity workspace;

  const WorkspaceStakeholdersScreen({super.key, required this.workspace});

  @override
  ConsumerState<WorkspaceStakeholdersScreen> createState() =>
      _WorkspaceStakeholdersScreenState();
}

class _WorkspaceStakeholdersScreenState
    extends ConsumerState<WorkspaceStakeholdersScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  static const _tabs = StakeholderStatus.values;
  final Set<String> _announcedFailedIds = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  bool _isAdmin(BuildContext context) {
    final user = authenticatedUser(context);
    if (user == null) return false;
    return AccessControl.isWorkspaceAdmin(
      workspace: widget.workspace,
      githubId: user.githubId.toString(),
    );
  }

  Future<void> _openInviteSheet() async {
    final user = authenticatedUser(context);
    if (user == null) return;
    final sent = await CustomBottomSheet.show<bool>(
      context: context,
      child: InviteStakeholdersSheet(
        workspaceId: widget.workspace.id,
        workspaceName: widget.workspace.name,
        invitedByUid: user.id,
        invitedByDisplayName: user.displayName.isNotEmpty
            ? user.displayName
            : user.githubUsername,
        inviterEmail: user.email,
      ),
    );
    if (sent == true && mounted) {
      showAppSuccess(context, 'Invitation emails queued');
    }
  }

  Future<void> _reinvite(StakeholderEntity stakeholder) async {
    try {
      final useCase = ref.read(reinviteStakeholderUseCaseProvider);
      await useCase(workspaceId: widget.workspace.id, stakeholder: stakeholder);
      if (mounted) {
        showAppSuccess(context, 'Re-invite sent');
      }
    } catch (e) {
      if (mounted) {
        showAppError(
          context,
          e,
          message: friendlyStakeholderMutationError(e, action: 're-invite'),
        );
      }
    }
  }

  Future<void> _resend(StakeholderEntity stakeholder) async {
    try {
      final useCase = ref.read(reinviteStakeholderUseCaseProvider);
      await useCase.resendPending(
        workspaceId: widget.workspace.id,
        stakeholder: stakeholder,
      );
      if (mounted) {
        showAppSuccess(context, 'Invitation email sent again');
      }
    } on StakeholderResendCooldownException catch (e) {
      if (mounted) {
        showAppError(context, e, message: e.toString());
      }
    } catch (e) {
      if (mounted) {
        showAppError(
          context,
          e,
          message: friendlyStakeholderMutationError(e, action: 'resend'),
        );
      }
    }
  }

  Future<void> _confirmRevoke(StakeholderEntity stakeholder) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Revoke invite?'),
        content: Text(
          'Remove the pending invitation for ${stakeholder.email}? '
          'They will no longer be able to use their invite link.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Revoke invite'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final useCase = ref.read(reinviteStakeholderUseCaseProvider);
      await useCase.revokePending(
        workspaceId: widget.workspace.id,
        stakeholder: stakeholder,
      );
      if (mounted) {
        showAppSuccess(context, 'Invitation revoked');
      }
    } catch (e) {
      if (mounted) {
        showAppError(
          context,
          e,
          message: friendlyStakeholderMutationError(e, action: 'revoke'),
        );
      }
    }
  }

  void _announceDeliveryFailures(List<StakeholderInviteDelivery> deliveries) {
    for (final delivery in deliveries) {
      if (!delivery.isFailed) {
        _announcedFailedIds.remove(delivery.stakeholderId);
        continue;
      }
      if (_announcedFailedIds.contains(delivery.stakeholderId)) continue;
      _announcedFailedIds.add(delivery.stakeholderId);
      final reason = delivery.reason?.trim();
      showAppError(
        context,
        null,
        message: reason != null && reason.isNotEmpty
            ? 'Invite email failed: $reason'
            : 'Invite email failed to send. Tap Resend to try again.',
      );
    }
  }

  StakeholderInviteDeliveryStatus _statusFor(
    StakeholderEntity stakeholder,
    Map<String, StakeholderInviteDelivery> byId,
  ) {
    final delivery = byId[stakeholder.id];
    if (delivery != null) return delivery.status;
    // Fresh pending invite — Cloud Function has not written a receipt yet.
    if (stakeholder.status == StakeholderStatus.pending) {
      return StakeholderInviteDeliveryStatus.sending;
    }
    return StakeholderInviteDeliveryStatus.unknown;
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAdmin(context)) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => context.pop(),
          ),
          title: const Text('Stakeholders'),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              'Only workspace admins can manage stakeholders.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(
                color: AppColors.mutedOf(context),
              ),
            ),
          ),
        ),
      );
    }

    final asyncStakeholders = ref.watch(
      workspaceStakeholdersProvider(widget.workspace.id),
    );
    final asyncDeliveries = ref.watch(
      workspaceStakeholderInviteDeliveriesProvider(widget.workspace.id),
    );
    final scheme = Theme.of(context).colorScheme;

    ref.listen<AsyncValue<List<StakeholderInviteDelivery>>>(
      workspaceStakeholderInviteDeliveriesProvider(widget.workspace.id),
      (previous, next) {
        next.whenData(_announceDeliveryFailures);
      },
    );

    return Scaffold(
      backgroundColor: AppColors.pageOf(context),
      appBar: AppBar(
        backgroundColor: AppColors.cardOf(context),
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: AppColors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Stakeholders',
              style: AppTextStyles.title.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.headingOf(context),
              ),
            ),
            Text(
              widget.workspace.name,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.mutedOf(context),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: MediaQuery.sizeOf(context).width < 400,
          labelColor: scheme.primary,
          unselectedLabelColor: AppColors.mutedOf(context),
          indicatorColor: scheme.primary,
          tabs: const [
            Tab(text: 'Pending'),
            Tab(text: 'Accepted'),
            Tab(text: 'Rejected'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Invite stakeholders',
            icon: const Icon(Icons.person_add_alt_1_rounded),
            onPressed: _openInviteSheet,
          ),
        ],
      ),
      floatingActionButton: MediaQuery.sizeOf(context).width >= 900
          ? null
          : FloatingActionButton.extended(
              onPressed: _openInviteSheet,
              backgroundColor: scheme.primaryContainer,
              foregroundColor: scheme.onPrimaryContainer,
              icon: const Icon(Icons.mail_outline_rounded),
              label: const Text('Invite'),
            ),
      body: asyncStakeholders.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              'Could not load stakeholders. Please try again.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(color: AppColors.error),
            ),
          ),
        ),
        data: (all) {
          final deliveries = asyncDeliveries.asData?.value ?? const [];
          final byId = {for (final d in deliveries) d.stakeholderId: d};
          return TabBarView(
            controller: _tabController,
            children: _tabs.map((status) {
              final list = StakeholderListFilter.byStatus(all, status);
              if (list.isEmpty) {
                return StakeholderTabEmptyState(
                  status: status,
                  onInvite: status == StakeholderStatus.pending
                      ? _openInviteSheet
                      : null,
                );
              }
              return LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 900;
                  final horizontalPadding = wide
                      ? AppSpacing.xl
                      : AppSpacing.md;
                  return ListView.separated(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      AppSpacing.md,
                      horizontalPadding,
                      AppSpacing.xxl,
                    ),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final stakeholder = list[index];
                      final delivery = byId[stakeholder.id];
                      final deliveryStatus = _statusFor(stakeholder, byId);
                      return _StakeholderTile(
                        stakeholder: stakeholder,
                        wide: wide,
                        deliveryStatus: status == StakeholderStatus.pending
                            ? deliveryStatus
                            : null,
                        deliveryReason: delivery?.reason,
                        onReinvite: status == StakeholderStatus.rejected
                            ? () => _reinvite(stakeholder)
                            : null,
                        onResend: status == StakeholderStatus.pending
                            ? () => _resend(stakeholder)
                            : null,
                        onRevoke: status == StakeholderStatus.pending
                            ? () => _confirmRevoke(stakeholder)
                            : null,
                      );
                    },
                  );
                },
              );
            }).toList(),
          );
        },
      ),
    );
  }
}

class _StakeholderTile extends StatelessWidget {
  final StakeholderEntity stakeholder;
  final bool wide;
  final StakeholderInviteDeliveryStatus? deliveryStatus;
  final String? deliveryReason;
  final VoidCallback? onReinvite;
  final VoidCallback? onResend;
  final VoidCallback? onRevoke;

  const _StakeholderTile({
    required this.stakeholder,
    required this.wide,
    this.deliveryStatus,
    this.deliveryReason,
    this.onReinvite,
    this.onResend,
    this.onRevoke,
  });

  bool get _resendOnCooldown => !StakeholderResendPolicy.canResend(
    lastNotifiedAt: stakeholder.lastNotifiedAt,
  );

  String? get _cooldownLabel {
    final remaining = StakeholderResendPolicy.timeUntilResend(
      lastNotifiedAt: stakeholder.lastNotifiedAt,
    );
    if (remaining == null) return null;
    if (remaining.inMinutes >= 1) {
      return 'Resend in ${remaining.inMinutes}m';
    }
    return 'Resend in ${remaining.inSeconds}s';
  }

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat.yMMMd().add_jm();
    final invited = dateFmt.format(stakeholder.invitedAt.toLocal());
    final failed = deliveryStatus == StakeholderInviteDeliveryStatus.failed;

    final actions = <Widget>[
      if (onResend != null)
        TextButton(
          onPressed: _resendOnCooldown ? null : onResend,
          child: Text(
            failed && !_resendOnCooldown
                ? 'Resend'
                : (_cooldownLabel ?? 'Resend'),
          ),
        ),
      if (onRevoke != null)
        TextButton(
          onPressed: onRevoke,
          child: Text(
            'Revoke',
            style: AppTextStyles.button.copyWith(color: AppColors.error),
          ),
        ),
      if (onReinvite != null)
        TextButton(onPressed: onReinvite, child: const Text('Re-invite')),
    ];

    final meta = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          stakeholder.email,
          style: AppTextStyles.body.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.headingOf(context),
          ),
          maxLines: wide ? 2 : 3,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Invited $invited',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.mutedOf(context),
              ),
            ),
            if (deliveryStatus != null)
              StakeholderDeliveryStatusChip(
                status: deliveryStatus!,
                reason: deliveryReason,
              ),
          ],
        ),
        if (failed && (deliveryReason?.isNotEmpty ?? false)) ...[
          const SizedBox(height: 4),
          Text(
            deliveryReason!,
            style: AppTextStyles.captionSmall.copyWith(color: AppColors.error),
          ),
        ],
      ],
    );

    return Material(
      color: AppColors.cardOf(context),
      borderRadius: AppRadius.mdBorderRadius,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(child: meta),
                  ...actions,
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  meta,
                  if (actions.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(spacing: 4, children: actions),
                  ],
                ],
              ),
      ),
    );
  }
}

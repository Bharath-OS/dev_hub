import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/layout/fab_scroll_padding.dart';
import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/routing/authenticated_user.dart';
import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_invite_delivery.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_profile.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_delivery_status_policy.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_invite_limit.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_list_identity.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_resend_policy.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_list_filter.dart';
import 'package:dev_hub/features/stakeholders/presentation/providers/stakeholders_providers.dart';
import 'package:dev_hub/features/stakeholders/presentation/stakeholder_invite_gate.dart';
import 'package:dev_hub/features/stakeholders/presentation/stakeholder_mutation_errors.dart';
import 'package:dev_hub/features/stakeholders/presentation/widgets/invite_stakeholders_sheet.dart';
import 'package:dev_hub/features/stakeholders/presentation/widgets/stakeholder_invite_limit_dialog.dart';
import 'package:dev_hub/features/stakeholders/presentation/widgets/stakeholder_delivery_status_chip.dart';
import 'package:dev_hub/features/stakeholders/presentation/widgets/stakeholder_tab_empty_state.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
  bool _deliveryLoadErrorLogged = false;
  bool _deliveryPermissionDenied = false;
  Timer? _sendingGraceTicker;

  /// True when the delivery-records stream failed with permission-denied
  /// (common before the new read rule is deployed). Soft-fail: hide banner,
  /// treat deliveries as empty so chips stay Pending.
  static bool isDeliveryPermissionDenied(Object? error) {
    if (error == null) return false;
    if (error is FirebaseException && error.code == 'permission-denied') {
      return true;
    }
    if (error is PermissionFailure) return true;
    final raw = error.toString().toLowerCase();
    return raw.contains('permission-denied') ||
        raw.contains('permission_denied') ||
        raw.contains('missing or insufficient permissions');
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _sendingGraceTicker?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  void _syncSendingGraceTicker({
    required List<StakeholderEntity> stakeholders,
    required Map<String, StakeholderInviteDelivery> byId,
  }) {
    final needsTick = stakeholders.any(
      (s) => stakeholderNeedsSendingGraceTicker(
        stakeholder: s,
        delivery: byId[s.id],
      ),
    );
    if (needsTick) {
      _sendingGraceTicker ??= Timer.periodic(const Duration(seconds: 20), (_) {
        if (mounted) setState(() {});
      });
    } else {
      _sendingGraceTicker?.cancel();
      _sendingGraceTicker = null;
    }
  }

  bool _isAdmin(BuildContext context) {
    final user = authenticatedUser(context);
    if (user == null) return false;
    return AccessControl.isWorkspaceAdmin(
      workspace: widget.workspace,
      githubId: user.githubId.toString(),
    );
  }

  Future<List<StakeholderEntity>> _currentStakeholders() async {
    final current = ref
        .read(workspaceStakeholdersProvider(widget.workspace.id))
        .asData
        ?.value;
    if (current != null) return current;
    try {
      return await ref.read(
        workspaceStakeholdersProvider(widget.workspace.id).future,
      );
    } catch (_) {
      return const [];
    }
  }

  Future<void> _openInviteSheet() async {
    final user = authenticatedUser(context);
    if (user == null) return;
    final existing = await _currentStakeholders();
    if (!mounted) return;
    final plan = await ensureStakeholderInviteAllowed(
      context: context,
      ref: ref,
      uid: user.id,
      existing: existing,
      additionalCount: 1,
      fallbackSubscription: user.subscription,
    );
    if (plan == null || !mounted) return;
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
      // Queue behind any visible delivery-failure snackbar.
      showAppSuccess(
        context,
        'Invitation emails queued',
        replaceCurrent: false,
      );
    }
  }

  Future<void> _reinvite(StakeholderEntity stakeholder) async {
    final user = authenticatedUser(context);
    if (user == null) return;
    final existing = await _currentStakeholders();
    if (!mounted) return;
    final plan = await ensureStakeholderInviteAllowed(
      context: context,
      ref: ref,
      uid: user.id,
      existing: existing,
      additionalCount: 1,
      fallbackSubscription: user.subscription,
    );
    if (plan == null || !mounted) return;
    try {
      final useCase = ref.read(reinviteStakeholderUseCaseProvider);
      await useCase(
        workspaceId: widget.workspace.id,
        stakeholder: stakeholder,
        existingStakeholders: existing,
        plan: plan,
      );
      if (mounted) {
        showAppSuccess(context, 'Re-invite sent', replaceCurrent: false);
      }
    } on StakeholderInviteLimitException {
      if (mounted) {
        await showStakeholderInviteLimitDialog(context);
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

  Future<void> _resend(
    StakeholderEntity stakeholder, {
    bool deliveryFailed = false,
  }) async {
    try {
      final useCase = ref.read(reinviteStakeholderUseCaseProvider);
      await useCase.resendPending(
        workspaceId: widget.workspace.id,
        stakeholder: stakeholder,
        deliveryFailed: deliveryFailed,
      );
      if (mounted) {
        showAppSuccess(
          context,
          'Invitation email sent again',
          replaceCurrent: false,
        );
      }
    } on StakeholderResendCooldownException catch (e) {
      if (mounted) {
        // Cooldown message is already user-facing copy (portal contract).
        showAppError(context, null, message: e.message);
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

  Future<void> _confirmRemove(StakeholderEntity stakeholder) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove stakeholder?'),
        content: Text(
          'Remove ${stakeholder.email} from this workspace? '
          'They will lose access until they are invited again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final useCase = ref.read(reinviteStakeholderUseCaseProvider);
      await useCase.removeAccepted(
        workspaceId: widget.workspace.id,
        stakeholder: stakeholder,
      );
      if (mounted) {
        showAppSuccess(context, 'Stakeholder removed', replaceCurrent: false);
      }
    } catch (e) {
      if (mounted) {
        showAppError(
          context,
          e,
          message: friendlyStakeholderMutationError(e, action: 'remove'),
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
        // Queue behind any visible delivery-failure snackbar.
        showAppSuccess(
          context,
          'Invitation revoked',
          replaceCurrent: false,
        );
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

  void _announceDeliveryFailures(
    List<StakeholderInviteDelivery> deliveries, {
    required List<StakeholderEntity> stakeholders,
  }) {
    final pendingIds = {
      for (final s in stakeholders)
        if (s.status == StakeholderStatus.pending) s.id,
    };
    final announced = ref.read(announcedStakeholderDeliveryFailureKeysProvider);
    final fresh = <StakeholderInviteDelivery>[];
    for (final delivery in deliveries) {
      if (!delivery.isFailed) continue;
      // Only announce for invites that are still pending.
      if (!pendingIds.contains(delivery.stakeholderId)) continue;
      final key = deliveryFailureAnnouncementKey(delivery);
      if (announced.contains(key)) continue;
      fresh.add(delivery);
    }
    if (fresh.isEmpty) return;

    ref
        .read(announcedStakeholderDeliveryFailureKeysProvider.notifier)
        .markAnnounced([
          for (final d in fresh) deliveryFailureAnnouncementKey(d),
        ]);

    if (fresh.length == 1) {
      // Delivery.reason is expected to be a mapped friendly string from
      // functions; never treat unknown/raw dumps as user copy.
      final reason = fresh.first.reason?.trim();
      final friendly = (reason != null &&
              reason.isNotEmpty &&
              !reason.contains('Exception') &&
              reason.length <= 120)
          ? 'Invite email failed: $reason'
          : 'Invite email failed to send. Tap Resend to try again.';
      showAppError(
        context,
        null,
        message: friendly,
        replaceCurrent: false,
      );
      return;
    }

    showAppError(
      context,
      null,
      message:
          '${fresh.length} invite emails failed to send. Tap Resend to try again.',
      replaceCurrent: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAdmin(context)) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () =>
                context.popOrGo(AppRoutePaths.workspace(widget.workspace.id)),
          ),
          title: Text('Stakeholders'),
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
    final profiles =
        ref
            .watch(workspaceStakeholderProfilesProvider(widget.workspace.id))
            .asData
            ?.value ??
        const <String, StakeholderProfile>{};
    final scheme = Theme.of(context).colorScheme;

    ref.listen<AsyncValue<List<StakeholderInviteDelivery>>>(
      workspaceStakeholderInviteDeliveriesProvider(widget.workspace.id),
      (previous, next) {
        next.when(
          data: (deliveries) {
            final stakeholders =
                ref
                    .read(workspaceStakeholdersProvider(widget.workspace.id))
                    .asData
                    ?.value ??
                const <StakeholderEntity>[];
            _announceDeliveryFailures(
              deliveries,
              stakeholders: stakeholders,
            );
          },
          loading: () {},
          error: (e, _) {
            final denied = isDeliveryPermissionDenied(e);
            if (denied != _deliveryPermissionDenied) {
              setState(() => _deliveryPermissionDenied = denied);
            }
            if (!_deliveryLoadErrorLogged) {
              _deliveryLoadErrorLogged = true;
              debugPrint(
                denied
                    ? 'Stakeholder invite delivery status unavailable '
                        '(permission-denied; rules may not be deployed yet): $e'
                    : 'Stakeholder invite delivery status unavailable: $e',
              );
            }
          },
        );
      },
    );

    // Deliveries may arrive before the stakeholder list; re-evaluate when
    // stakeholders load so pending failures are announced.
    ref.listen<AsyncValue<List<StakeholderEntity>>>(
      workspaceStakeholdersProvider(widget.workspace.id),
      (previous, next) {
        next.whenData((stakeholders) {
          final deliveries =
              ref
                  .read(
                    workspaceStakeholderInviteDeliveriesProvider(
                      widget.workspace.id,
                    ),
                  )
                  .asData
                  ?.value;
          if (deliveries == null) return;
          _announceDeliveryFailures(
            deliveries,
            stakeholders: stakeholders,
          );
        });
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
          onPressed: () =>
              context.popOrGo(AppRoutePaths.workspace(widget.workspace.id)),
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
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openInviteSheet,
        backgroundColor: scheme.primaryContainer,
        foregroundColor: scheme.onPrimaryContainer,
        icon: Icon(Icons.mail_outline_rounded),
        label: Text('Invite'),
      ),
      body: asyncStakeholders.when(
        loading: () => Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              'Could not load stakeholders. Please try again.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(color: AppColors.errorOf(context)),
            ),
          ),
        ),
        data: (all) {
          final deliveries = asyncDeliveries.asData?.value ?? const [];
          final byId = {for (final d in deliveries) d.stakeholderId: d};
          _syncSendingGraceTicker(stakeholders: all, byId: byId);

          final deliveryDenied = asyncDeliveries.hasError &&
              (isDeliveryPermissionDenied(asyncDeliveries.error) ||
                  _deliveryPermissionDenied);

          return Column(
            children: [
              // Keep Retry banner for unexpected errors; permission-denied is
              // expected until delivery-record rules deploy — stay quiet.
              if (asyncDeliveries.hasError && !deliveryDenied)
                Material(
                  color: AppColors.errorContainer,
                  child: ListTile(
                    dense: true,
                    leading: Icon(
                      Icons.warning_amber_rounded,
                      color: AppColors.onErrorContainer,
                    ),
                    title: Text(
                      "Couldn't load delivery status",
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.onErrorContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: TextButton(
                      onPressed: () {
                        ref.invalidate(
                          workspaceStakeholderInviteDeliveriesProvider(
                            widget.workspace.id,
                          ),
                        );
                      },
                      child: Text(
                        'Retry',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.onErrorContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: TabBarView(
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
                            fabListBottomPadding(context, hasFab: true),
                          ),
                          itemCount: list.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final stakeholder = list[index];
                            final delivery = byId[stakeholder.id];
                            final deliveryStatus =
                                status == StakeholderStatus.pending
                                ? resolveStakeholderDeliveryChipStatus(
                                    stakeholder: stakeholder,
                                    delivery: delivery,
                                  )
                                : null;
                            final failed =
                                deliveryStatus ==
                                StakeholderInviteDeliveryStatus.failed;
                            return _StakeholderTile(
                              stakeholder: stakeholder,
                              profile: profiles[stakeholder.id],
                              wide: wide,
                              deliveryStatus: deliveryStatus,
                              deliveryReason: delivery?.reason,
                              onReinvite:
                                  status == StakeholderStatus.rejected
                                  ? () => _reinvite(stakeholder)
                                  : null,
                              onResend: status == StakeholderStatus.pending
                                  ? () => _resend(
                                      stakeholder,
                                      deliveryFailed: failed,
                                    )
                                  : null,
                              onRevoke: status == StakeholderStatus.pending
                                  ? () => _confirmRevoke(stakeholder)
                                  : null,
                              onRemove: status == StakeholderStatus.accepted
                                  ? () => _confirmRemove(stakeholder)
                                  : null,
                            );
                          },
                        );
                      },
                    );
                  }).toList(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StakeholderTile extends StatelessWidget {
  final StakeholderEntity stakeholder;
  final StakeholderProfile? profile;
  final bool wide;
  final StakeholderInviteDeliveryStatus? deliveryStatus;
  final String? deliveryReason;
  final VoidCallback? onReinvite;
  final VoidCallback? onResend;
  final VoidCallback? onRevoke;
  final VoidCallback? onRemove;

  const _StakeholderTile({
    required this.stakeholder,
    this.profile,
    required this.wide,
    this.deliveryStatus,
    this.deliveryReason,
    this.onReinvite,
    this.onResend,
    this.onRevoke,
    this.onRemove,
  });

  bool get _deliveryFailed =>
      deliveryStatus == StakeholderInviteDeliveryStatus.failed;

  bool get _resendOnCooldown => !StakeholderResendPolicy.canResend(
    lastNotifiedAt: stakeholder.lastNotifiedAt,
    deliveryFailed: _deliveryFailed,
  );

  String? get _cooldownLabel {
    final remaining = StakeholderResendPolicy.timeUntilResend(
      lastNotifiedAt: stakeholder.lastNotifiedAt,
      deliveryFailed: _deliveryFailed,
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
    final failed = _deliveryFailed;

    final actions = <Widget>[
      if (onResend != null)
        TextButton(
          onPressed: _resendOnCooldown ? null : onResend,
          // Material disables TextButtons at ~38% opacity — too faint.
          // Use a full-opacity readable token for the cooldown label.
          style: TextButton.styleFrom(
            foregroundColor: AppColors.linkOf(context),
            disabledForegroundColor: AppColors.headingOf(context),
          ),
          child: Text(
            _cooldownLabel ?? 'Resend',
            style: _resendOnCooldown
                ? AppTextStyles.button.copyWith(
                    color: AppColors.headingOf(context),
                  )
                : AppTextStyles.button.copyWith(
                    color: AppColors.linkOf(context),
                  ),
          ),
        ),
      if (onRevoke != null)
        TextButton(
          onPressed: onRevoke,
          child: Text(
            'Revoke',
            style: AppTextStyles.button.copyWith(color: AppColors.errorOf(context)),
          ),
        ),
      if (onRemove != null)
        TextButton(
          onPressed: onRemove,
          child: Text(
            'Remove',
            style: AppTextStyles.button.copyWith(color: AppColors.errorOf(context)),
          ),
        ),
      if (onReinvite != null)
        TextButton(onPressed: onReinvite, child: Text('Re-invite')),
    ];

    final identity = StakeholderListIdentity.from(
      stakeholder: stakeholder,
      profile: profile,
    );
    final photoUrl = identity.photoUrl;
    final avatar = identity.showAvatar
        ? Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: CircleAvatar(
              key: Key('stakeholder-avatar-${stakeholder.id}'),
              radius: 20,
              backgroundImage: photoUrl == null ? null : NetworkImage(photoUrl),
              onBackgroundImageError: photoUrl == null ? null : (_, _) {},
              child: photoUrl == null
                  ? Text(
                      identity.title.isEmpty
                          ? '?'
                          : identity.title.substring(0, 1).toUpperCase(),
                    )
                  : null,
            ),
          )
        : null;

    final meta = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          identity.title,
          style: AppTextStyles.body.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.headingOf(context),
          ),
          maxLines: wide ? 2 : 3,
          overflow: TextOverflow.ellipsis,
        ),
        if (identity.subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            identity.subtitle!,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.mutedOf(context),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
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
                  ?avatar,
                  Expanded(child: meta),
                  ...actions,
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ?avatar,
                      Expanded(child: meta),
                    ],
                  ),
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

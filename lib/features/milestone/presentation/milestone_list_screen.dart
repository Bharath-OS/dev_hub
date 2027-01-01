import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/layout/fab_scroll_padding.dart';
import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/core/auth/auth_session_user.dart';
import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/core/utils/show_alert_dialog.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/membership/bloc/watch_members_bloc/watch_members_bloc.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/milestone/bloc/watch_milestones_bloc/watch_milestones_bloc.dart';
import 'package:dev_hub/features/milestone/domain/entity/milestone_entity.dart';
import 'package:dev_hub/features/milestone/presentation/create_edit_milestone_sheet.dart';
import 'package:dev_hub/features/milestone/presentation/widgets/milestone_list_tile.dart';
import 'package:dev_hub/features/milestone/providers/milestones_provider.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_completion_celebration.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class MilestoneListScreen extends ConsumerStatefulWidget {
  final WorkspaceEntity workspace;

  const MilestoneListScreen({super.key, required this.workspace});

  @override
  ConsumerState<MilestoneListScreen> createState() =>
      _MilestoneListScreenState();
}

class _MilestoneListScreenState extends ConsumerState<MilestoneListScreen> {
  String _username = '';
  String _githubId = '';
  _MilestoneFilter _filter = _MilestoneFilter.open;

  @override
  void initState() {
    super.initState();
    final authState = context.read<AuthBloc>().state;
    if (authState is AuthenticatedState) {
      _username = authState.user.githubUsername;
      _githubId = authState.user.githubId.toString();
    }

    context.read<WatchMilestonesBloc>().add(
      WatchAllMilestonesEvent(widget.workspace.id),
    );

    final membersState = context.read<WatchMembersBloc>().state;
    if ((membersState is! MembersLoaded &&
            membersState is! MembersLoadingState) ||
        membersState.isForOtherWorkspace(widget.workspace.id)) {
      context.read<WatchMembersBloc>().add(
        WatchAllMembersEvent(widget.workspace.id),
      );
    }
  }

  (String owner, String repo) get _ownerRepo {
    final full = widget.workspace.repositoryName;
    final parts = full.split('/');
    if (parts.length >= 2) {
      return (parts.first, parts.sublist(1).join('/'));
    }
    return (widget.workspace.githubOrgLogin, full);
  }

  bool _canManage(List<MemberEntity> members) {
    return AccessControl.canManageMilestones(
      workspace: widget.workspace,
      githubId: _githubId,
      githubUsername: _username,
      members: members,
    );
  }

  void _openCreateEdit({required bool canManage, MilestoneEntity? milestone}) {
    if (!canManage) return;
    final (owner, repo) = _ownerRepo;
    CustomBottomSheet.show(
      context: context,
      child: CreateEditMilestoneSheet(
        workspaceId: widget.workspace.id,
        owner: owner,
        repo: repo,
        createdBy: _username,
        milestone: milestone,
      ),
    );
  }

  Future<void> _confirmDelete(MilestoneEntity milestone) async {
    final confirmed = await showAlertDialog(
      context: context,
      title: 'Delete milestone',
      description:
          'Delete "${milestone.title}"? Issues stay intact; only the milestone link is removed from tracking.',
    );
    if (confirmed != true || !mounted) return;

    final notifier = ref.read(milestonesProvider(widget.workspace.id).notifier);
    final ok = await notifier.delete(milestone.id);
    if (!mounted) return;
    if (ok) {
      showAppSuccess(context, 'Milestone deleted');
    } else {
      showAppError(
        context,
        ref.read(milestonesProvider(widget.workspace.id)).error,
      );
    }
  }

  Future<void> _closeMilestone(MilestoneEntity milestone) async {
    final user = userFromAuthState(context.read<AuthBloc>().state);
    final ok = await ref
        .read(milestonesProvider(widget.workspace.id).notifier)
        .close(
          milestone.id,
          actorUid: user?.id,
          actorLogin: user?.githubUsername,
          actorName: (user?.displayName.trim().isNotEmpty ?? false)
              ? user!.displayName
              : user?.githubUsername,
        );
    if (!mounted) return;
    if (ok) {
      showAppSuccess(context, 'Milestone closed');
      TaskCompletionCelebration.show(context);
    } else {
      showAppError(
        context,
        ref.read(milestonesProvider(widget.workspace.id)).error,
      );
    }
  }

  Future<void> _reopenMilestone(MilestoneEntity milestone) async {
    final ok = await ref
        .read(milestonesProvider(widget.workspace.id).notifier)
        .reopen(milestone.id);
    if (!mounted) return;
    if (ok) {
      showAppSuccess(context, 'Milestone reopened');
    } else {
      showAppError(
        context,
        ref.read(milestonesProvider(widget.workspace.id)).error,
      );
    }
  }

  void _retryWatch() {
    context.read<WatchMilestonesBloc>().add(
      WatchAllMilestonesEvent(widget.workspace.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WatchMembersBloc, WatchMembersState>(
      builder: (context, membersState) {
        final members = membersState is MembersLoaded
            ? membersState.members
            : <MemberEntity>[];
        final canManage = _canManage(members);

        return Scaffold(
          backgroundColor: AppColors.pageOf(context),
          appBar: AppBar(
            backgroundColor: AppColors.cardOf(context),
            elevation: 0,
            scrolledUnderElevation: 0,
            surfaceTintColor: AppColors.transparent,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: AppColors.headingOf(context)),
              onPressed: () =>
                  context.popOrGo(AppRoutePaths.workspace(widget.workspace.id)),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Milestones',
                  style: AppTextStyles.heading.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.headingOf(context),
                  ),
                ),
                Text(
                  widget.workspace.name,
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 12,
                    color: AppColors.mutedOf(context),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          floatingActionButton: canManage
              ? FloatingActionButton.extended(
                  onPressed: () => _openCreateEdit(canManage: canManage),
                  backgroundColor: AppColors.primaryFillOf(context),
                  foregroundColor: AppColors.onPrimaryFillOf(context),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Create milestone'),
                )
              : null,
          body: BlocBuilder<WatchMilestonesBloc, WatchMilestonesState>(
            builder: (context, state) {
              if (state is WatchMilestonesLoading ||
                  state is WatchMilestonesInitial) {
                return const Center(child: CircularProgressIndicator());
              }
              if (state is WatchMilestonesFailure) {
                return _ErrorState(
                  message: failureMessage(
                    state.message,
                    fallback: 'Could not load milestones. Please try again.',
                  ),
                  onRetry: _retryWatch,
                );
              }
              if (state is! WatchMilestonesLoaded) {
                return const SizedBox.shrink();
              }
              if (state.workspaceId != widget.workspace.id) {
                return const Center(child: CircularProgressIndicator());
              }

              final open = state.openMilestones;
              final closed = state.closedMilestones;
              final overdue = state.overdueMilestones;
              final all = state.milestones;

              if (all.isEmpty) {
                return _EmptyState(
                  canManage: canManage,
                  onCreate: () => _openCreateEdit(canManage: canManage),
                );
              }

              final visible = switch (_filter) {
                _MilestoneFilter.open => open,
                _MilestoneFilter.closed => closed,
                _MilestoneFilter.overdue => overdue,
                _MilestoneFilter.all => all,
              };

              return RefreshIndicator(
                color: AppColors.primaryTextOf(context),
                onRefresh: () async => _retryWatch(),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  slivers: [
                    SliverToBoxAdapter(
                      child: _OverviewHeader(
                        active: state.activeMilestone,
                        openCount: open.length,
                        closedCount: closed.length,
                        overdueCount: overdue.length,
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.sm,
                          AppSpacing.md,
                          AppSpacing.sm,
                        ),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _FilterChip(
                              label: 'Open',
                              count: open.length,
                              selected: _filter == _MilestoneFilter.open,
                              onTap: () => setState(
                                () => _filter = _MilestoneFilter.open,
                              ),
                            ),
                            _FilterChip(
                              label: 'Closed',
                              count: closed.length,
                              selected: _filter == _MilestoneFilter.closed,
                              onTap: () => setState(
                                () => _filter = _MilestoneFilter.closed,
                              ),
                            ),
                            _FilterChip(
                              label: 'Overdue',
                              count: overdue.length,
                              selected: _filter == _MilestoneFilter.overdue,
                              onTap: () => setState(
                                () => _filter = _MilestoneFilter.overdue,
                              ),
                            ),
                            _FilterChip(
                              label: 'All',
                              count: all.length,
                              selected: _filter == _MilestoneFilter.all,
                              onTap: () => setState(
                                () => _filter = _MilestoneFilter.all,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (visible.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _FilterEmptyState(filter: _filter),
                      )
                    else
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.xs,
                          AppSpacing.md,
                          fabListBottomPadding(context, hasFab: canManage),
                        ),
                        sliver: SliverList.separated(
                          itemCount: visible.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final m = visible[index];
                            return MilestoneListTile(
                              milestone: m,
                              canManage: canManage,
                              onEdit: () => _openCreateEdit(
                                canManage: canManage,
                                milestone: m,
                              ),
                              onClose: () => _closeMilestone(m),
                              onReopen: () => _reopenMilestone(m),
                              onDelete: () => _confirmDelete(m),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

enum _MilestoneFilter { open, closed, overdue, all }

class _OverviewHeader extends StatelessWidget {
  final MilestoneEntity? active;
  final int openCount;
  final int closedCount;
  final int overdueCount;

  const _OverviewHeader({
    required this.active,
    required this.openCount,
    required this.closedCount,
    required this.overdueCount,
  });

  String _dueLabel(MilestoneEntity m) {
    if (m.dueDate == null) return 'No due date';
    if (m.isOverdue) {
      final days = m.daysOverdue;
      if (days <= 0) return 'Overdue today';
      return days == 1 ? 'Overdue · 1 day' : 'Overdue · $days days';
    }
    final due = DateTime(m.dueDate!.year, m.dueDate!.month, m.dueDate!.day);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final daysLeft = due.difference(today).inDays;
    if (daysLeft == 0) return 'Due today';
    if (daysLeft == 1) return 'Due in 1 day';
    if (daysLeft <= 14) return 'Due in $daysLeft days';
    return 'Due · ${DateFormat.yMMMd().format(m.dueDate!)}';
  }

  @override
  Widget build(BuildContext context) {
    final milestone = active;
    final isOverdue = milestone?.isOverdue ?? false;
    final percent = milestone == null
        ? 0
        : (milestone.progress * 100).clamp(0, 100).toInt();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      padding: const EdgeInsets.all(AppSpacing.paddingCard),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.overviewGradientStart,
            AppColors.overviewGradientEnd,
          ],
        ),
        borderRadius: AppRadius.lgBorderRadius,
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryFillOf(context).withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                milestone == null
                    ? 'MILESTONES'
                    : (isOverdue ? 'OVERDUE' : 'CURRENT MILESTONE'),
                style: AppTextStyles.caption.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                  color: AppColors.white,
                ),
              ),
              if (isOverdue) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warningContainerOf(context),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'OVERDUE',
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: AppColors.onWarningContainerOf(context),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          if (milestone == null) ...[
            Text(
              'No open milestone right now',
              style: AppTextStyles.title.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.white,
                height: 1.3,
              ),
            ),
            if (closedCount > 0) ...[
              const SizedBox(height: 6),
              Text(
                closedCount == 1
                    ? '1 closed milestone'
                    : '$closedCount closed milestones',
                style: AppTextStyles.caption.copyWith(
                  fontSize: 13,
                  color: AppColors.white,
                ),
              ),
            ],
          ] else ...[
            Text(
              milestone.title,
              style: AppTextStyles.title.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.white,
                height: 1.25,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: milestone.progress.clamp(0.0, 1.0),
                      minHeight: 8,
                      backgroundColor: AppColors.white.withValues(alpha: 0.25),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isOverdue
                            ? AppColors.warningContainer
                            : AppColors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '$percent%',
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '${_dueLabel(milestone)}  ·  '
              '${milestone.closedIssueCount}/${milestone.totalIssueCount} done',
              style: AppTextStyles.caption.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.white,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _HeaderStat(value: '$openCount', label: 'Open'),
              ),
              Container(
                width: 1,
                height: 36,
                color: AppColors.white.withValues(alpha: 0.25),
              ),
              Expanded(
                child: _HeaderStat(value: '$closedCount', label: 'Closed'),
              ),
              Container(
                width: 1,
                height: 36,
                color: AppColors.white.withValues(alpha: 0.25),
              ),
              Expanded(
                child: _HeaderStat(value: '$overdueCount', label: 'Overdue'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  final String value;
  final String label;

  const _HeaderStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: AppTextStyles.title.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.white,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            fontSize: 11,
            color: AppColors.white,
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? AppColors.primaryFillOf(context)
          : AppColors.cardOf(context),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? AppColors.primaryFillOf(context)
                  : AppColors.borderOf(context),
            ),
          ),
          child: Text(
            '$label · $count',
            style: AppTextStyles.caption.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected
                  ? AppColors.onPrimaryFillOf(context)
                  : AppColors.mutedOf(context),
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterEmptyState extends StatelessWidget {
  final _MilestoneFilter filter;

  const _FilterEmptyState({required this.filter});

  @override
  Widget build(BuildContext context) {
    final label = switch (filter) {
      _MilestoneFilter.open => 'No open milestones',
      _MilestoneFilter.closed => 'No closed milestones',
      _MilestoneFilter.overdue => 'No overdue milestones',
      _MilestoneFilter.all => 'No milestones',
    };
    return Center(
      child: Text(
        label,
        style: AppTextStyles.body.copyWith(color: AppColors.mutedOf(context)),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final bool canManage;
  final VoidCallback onCreate;

  const _EmptyState({required this.canManage, required this.onCreate});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.pillOf(context),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                Icons.flag_rounded,
                size: 34,
                color: AppColors.primaryTextOf(context),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No milestones yet',
              style: AppTextStyles.title.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.headingOf(context),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              canManage
                  ? 'Create a milestone to track release progress across your teams.'
                  : 'Milestones will show up here once a workspace admin creates them.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(
                color: AppColors.mutedOf(context),
                fontSize: 14,
                height: 1.4,
              ),
            ),
            if (canManage) ...[
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: onCreate,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryFillOf(context),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.mdBorderRadius,
                  ),
                ),
                icon: Icon(
                  Icons.add_rounded,
                  color: AppColors.onPrimaryFillOf(context),
                ),
                label: Text(
                  'Create milestone',
                  style: AppTextStyles.button.copyWith(
                    color: AppColors.onPrimaryFillOf(context),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.errorContainerOf(context),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                Icons.error_outline_rounded,
                color: AppColors.errorOf(context),
                size: 30,
              ),
            ),
            SizedBox(height: 14),
            Text(
              'Couldn’t load milestones',
              style: AppTextStyles.title.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.headingOf(context),
              ),
            ),
            SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(
                color: AppColors.mutedOf(context),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryFillOf(context),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
              child: Text(
                'Retry',
                style: AppTextStyles.button.copyWith(
                  color: AppColors.onPrimaryFillOf(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

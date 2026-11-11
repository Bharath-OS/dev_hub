import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/core/utils/show_alert_dialog.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/milestone/domain/entity/milestone_entity.dart';
import 'package:dev_hub/features/milestone/presentation/create_edit_milestone_sheet.dart';
import 'package:dev_hub/features/milestone/presentation/widgets/milestone_list_tile.dart';
import 'package:dev_hub/features/milestone/providers/milestones_provider.dart';
import 'package:dev_hub/features/milestone/providers/repo_permission_provider.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:dev_hub/shared/presentation/widgets/snack_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MilestoneListScreen extends ConsumerStatefulWidget {
  final WorkspaceEntity workspace;

  const MilestoneListScreen({super.key, required this.workspace});

  @override
  ConsumerState<MilestoneListScreen> createState() =>
      _MilestoneListScreenState();
}

class _MilestoneListScreenState extends ConsumerState<MilestoneListScreen> {
  String? _permissionKey;
  String _username = '';
  bool _isDeveloper = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _bootstrap();
    });
  }

  void _bootstrap() {
    final authState = context.read<AuthBloc>().state;
    if (authState is AuthenticatedState) {
      _username = authState.user.githubUsername;
      _isDeveloper = AccessControl.isOrgMember(authState.user.currentRole);
    }

    final repoFullName = widget.workspace.repositoryName;
    ref.read(milestonesProvider(widget.workspace.id).notifier).load();

    if (repoFullName.isNotEmpty && _username.isNotEmpty) {
      _permissionKey = repoPermissionKey(
        orgNameWithRepoName: repoFullName,
        username: _username,
      );
      ref.read(repoPermissionProvider(_permissionKey!).notifier).load();
    }
    setState(() {});
  }

  (String owner, String repo) get _ownerRepo {
    final full = widget.workspace.repositoryName;
    final parts = full.split('/');
    if (parts.length >= 2) {
      return (parts.first, parts.sublist(1).join('/'));
    }
    return (widget.workspace.githubOrgLogin, full);
  }

  bool get _canManage {
    if (_isDeveloper) return false;
    final key = _permissionKey;
    if (key == null) return false;
    return ref.watch(repoPermissionProvider(key)).canManageMilestones;
  }

  void _openCreateEdit({MilestoneEntity? milestone}) {
    if (!_canManage) return;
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

    final ok = await ref
        .read(milestonesProvider(widget.workspace.id).notifier)
        .delete(milestone.id);
    if (!mounted) return;
    CustomSnackBar.show(
      context: context,
      message: ok ? 'Milestone deleted' : 'Failed to delete milestone',
      color: ok ? AppColors.success : AppColors.error,
    );
  }

  Future<void> _closeMilestone(MilestoneEntity milestone) async {
    final ok = await ref
        .read(milestonesProvider(widget.workspace.id).notifier)
        .close(milestone.id);
    if (!mounted) return;
    CustomSnackBar.show(
      context: context,
      message: ok ? 'Milestone closed' : 'Failed to close milestone',
      color: ok ? AppColors.success : AppColors.error,
    );
  }

  Future<void> _reopenMilestone(MilestoneEntity milestone) async {
    final ok = await ref
        .read(milestonesProvider(widget.workspace.id).notifier)
        .reopen(milestone.id);
    if (!mounted) return;
    CustomSnackBar.show(
      context: context,
      message: ok ? 'Milestone reopened' : 'Failed to reopen milestone',
      color: ok ? AppColors.success : AppColors.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(milestonesProvider(widget.workspace.id));
    final canManage = _canManage;
    final permLoading = _permissionKey != null &&
        ref.watch(repoPermissionProvider(_permissionKey!)).isLoading;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Milestones',
          style: AppTextStyles.heading.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.headingTextColor,
          ),
        ),
        actions: [
          if (canManage)
            IconButton(
              tooltip: 'New milestone',
              onPressed: () => _openCreateEdit(),
              icon: const Icon(Icons.add, color: AppColors.primaryContainer),
            ),
        ],
      ),
      floatingActionButton: canManage
          ? FloatingActionButton(
              onPressed: () => _openCreateEdit(),
              backgroundColor: AppColors.primaryContainer,
              shape: const CircleBorder(),
              child: const Icon(Icons.flag, color: AppColors.white),
            )
          : null,
      body: state.isLoading || permLoading
          ? const Center(child: CircularProgressIndicator())
          : state.error != null && state.milestones.isEmpty
              ? _ErrorState(
                  message: state.error!,
                  onRetry: () {
                    ref
                        .read(milestonesProvider(widget.workspace.id).notifier)
                        .load();
                    if (_permissionKey != null) {
                      ref
                          .read(
                            repoPermissionProvider(_permissionKey!).notifier,
                          )
                          .load();
                    }
                  },
                )
              : state.milestones.isEmpty
                  ? _EmptyState(canManage: canManage, onCreate: _openCreateEdit)
                  : RefreshIndicator(
                      color: AppColors.primaryContainer,
                      onRefresh: () => ref
                          .read(
                            milestonesProvider(widget.workspace.id).notifier,
                          )
                          .load(),
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.sm,
                          AppSpacing.md,
                          88,
                        ),
                        children: [
                          if (!canManage && !permLoading)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(
                                'You can view milestones. Write access is required to create or edit them.',
                                style: AppTextStyles.caption.copyWith(
                                  color: AppColors.mutedTextColor,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          if (state.openMilestones.isNotEmpty) ...[
                            _SectionLabel(
                              label: 'Open',
                              count: state.openMilestones.length,
                            ),
                            const SizedBox(height: 8),
                            ...state.openMilestones.map(
                              (m) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: MilestoneListTile(
                                  milestone: m,
                                  canManage: canManage,
                                  onEdit: () => _openCreateEdit(milestone: m),
                                  onClose: () => _closeMilestone(m),
                                  onDelete: () => _confirmDelete(m),
                                ),
                              ),
                            ),
                          ],
                          if (state.closedMilestones.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            _SectionLabel(
                              label: 'Closed',
                              count: state.closedMilestones.length,
                            ),
                            const SizedBox(height: 8),
                            ...state.closedMilestones.map(
                              (m) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: MilestoneListTile(
                                  milestone: m,
                                  canManage: canManage,
                                  onEdit: () => _openCreateEdit(milestone: m),
                                  onReopen: () => _reopenMilestone(m),
                                  onDelete: () => _confirmDelete(m),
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

class _SectionLabel extends StatelessWidget {
  final String label;
  final int count;

  const _SectionLabel({required this.label, required this.count});

  @override
  Widget build(BuildContext context) {
    return Text(
      '$label · $count',
      style: AppTextStyles.caption.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.mutedTextColor,
        letterSpacing: 0.2,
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
            Icon(
              Icons.flag_outlined,
              size: 48,
              color: AppColors.outline.withValues(alpha: 0.8),
            ),
            const SizedBox(height: 12),
            Text(
              'No milestones yet',
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.headingTextColor,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              canManage
                  ? 'Create a milestone to track release progress across teams.'
                  : 'Milestones will show up here once someone with write access creates them.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(
                color: AppColors.mutedTextColor,
                fontSize: 13,
              ),
            ),
            if (canManage) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onCreate,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryContainer,
                ),
                icon: const Icon(Icons.add, color: AppColors.white),
                label: const Text(
                  'New milestone',
                  style: TextStyle(color: AppColors.white),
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
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(color: AppColors.error),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryContainer,
              ),
              child: const Text('Retry', style: TextStyle(color: AppColors.white)),
            ),
          ],
        ),
      ),
    );
  }
}

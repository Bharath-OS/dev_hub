import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/routing/authenticated_user.dart';
import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_list_filter.dart';
import 'package:dev_hub/features/stakeholders/presentation/providers/stakeholders_providers.dart';
import 'package:dev_hub/features/stakeholders/presentation/widgets/invite_stakeholders_sheet.dart';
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

  void _openInviteSheet() {
    final user = authenticatedUser(context);
    if (user == null) return;
    CustomBottomSheet.show<bool>(
      context: context,
      child: InviteStakeholdersSheet(
        workspaceId: widget.workspace.id,
        workspaceName: widget.workspace.name,
        invitedByUid: user.id,
        invitedByDisplayName: user.displayName.isNotEmpty
            ? user.displayName
            : user.githubUsername,
      ),
    );
  }

  Future<void> _reinvite(StakeholderEntity stakeholder) async {
    try {
      final useCase = ref.read(reinviteStakeholderUseCaseProvider);
      await useCase(workspaceId: widget.workspace.id, stakeholder: stakeholder);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Re-invite sent')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Re-invite failed: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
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
        body: const Center(
          child: Text('Only workspace admins can manage stakeholders.'),
        ),
      );
    }

    final asyncStakeholders = ref.watch(
      workspaceStakeholdersProvider(widget.workspace.id),
    );

    return Scaffold(
      backgroundColor: AppColors.surfaceContainerLow,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Stakeholders',
              style: AppTextStyles.heading.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              widget.workspace.name,
              style: AppTextStyles.caption.copyWith(
                fontSize: 12,
                color: AppColors.mutedTextColor,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primaryContainer,
          unselectedLabelColor: AppColors.mutedTextColor,
          indicatorColor: AppColors.primaryContainer,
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openInviteSheet,
        backgroundColor: AppColors.primaryContainer,
        foregroundColor: AppColors.white,
        icon: const Icon(Icons.mail_outline_rounded),
        label: const Text('Invite'),
      ),
      body: asyncStakeholders.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Could not load stakeholders: $e')),
        data: (all) {
          return TabBarView(
            controller: _tabController,
            children: _tabs.map((status) {
              final list = StakeholderListFilter.byStatus(all, status);
              if (list.isEmpty) {
                return Center(
                  child: Text(
                    'No ${status.name} invites',
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.mutedTextColor,
                    ),
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.md),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final stakeholder = list[index];
                  return _StakeholderTile(
                    stakeholder: stakeholder,
                    onReinvite: status == StakeholderStatus.rejected
                        ? () => _reinvite(stakeholder)
                        : null,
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
  final VoidCallback? onReinvite;

  const _StakeholderTile({required this.stakeholder, this.onReinvite});

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat.yMMMd().add_jm();
    final invited = dateFmt.format(stakeholder.invitedAt.toLocal());

    return Material(
      color: AppColors.white,
      borderRadius: AppRadius.mdBorderRadius,
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: AppRadius.mdBorderRadius),
        title: Text(
          stakeholder.email,
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Text('Invited $invited'),
        trailing: onReinvite != null
            ? TextButton(onPressed: onReinvite, child: const Text('Re-invite'))
            : null,
      ),
    );
  }
}

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/core/utils/entity_initials.dart';
import 'package:dev_hub/core/utils/show_alert_dialog.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/membership/bloc/watch_members_bloc/watch_members_bloc.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/membership/presentation/member%20invitation/pages/invite_member_sheet.dart';
import 'package:dev_hub/features/milestone/bloc/watch_milestones_bloc/watch_milestones_bloc.dart';
import 'package:dev_hub/features/milestone/domain/entity/milestone_entity.dart';
import 'package:dev_hub/features/github_app/presentation/widgets/github_app_feature_entries.dart';
import 'package:dev_hub/features/github_app/presentation/widgets/github_app_status_card.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_action_bloc/workspace_action_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

/// Workspace profile / details: identity, repo, milestones, and members.
class WorkspaceInfoScreen extends StatefulWidget {
  final WorkspaceEntity workspace;

  const WorkspaceInfoScreen({super.key, required this.workspace});

  @override
  State<WorkspaceInfoScreen> createState() => _WorkspaceInfoScreenState();
}

class _WorkspaceInfoScreenState extends State<WorkspaceInfoScreen> {
  bool _leaveInProgress = false;

  @override
  void initState() {
    super.initState();
    final workspaceId = widget.workspace.id;
    context.read<WatchMembersBloc>().add(WatchAllMembersEvent(workspaceId));

    final milestonesState = context.read<WatchMilestonesBloc>().state;
    final sameWorkspace =
        milestonesState is WatchMilestonesLoaded &&
        milestonesState.workspaceId == workspaceId;
    if (!sameWorkspace) {
      context.read<WatchMilestonesBloc>().add(
        WatchAllMilestonesEvent(workspaceId),
      );
    }
  }

  String _initials(String name) => entityInitials(name, fallback: 'WS');

  String get _repoLabel {
    final repo = widget.workspace.repositoryName;
    if (repo.isEmpty) return 'No repository linked';
    if (repo.startsWith('http')) return repo;
    return repo;
  }

  String? get _myGithubId {
    final auth = context.read<AuthBloc>().state;
    if (auth is AuthenticatedState) return '${auth.user.githubId}';
    return null;
  }

  String? get _myUsername {
    final auth = context.read<AuthBloc>().state;
    if (auth is AuthenticatedState) return auth.user.githubUsername;
    return null;
  }

  bool _isMe(MemberEntity member) {
    final id = _myGithubId;
    final username = _myUsername;
    if (id != null && member.uid == id) return true;
    if (username != null &&
        member.githubUsername.toLowerCase() == username.toLowerCase()) {
      return true;
    }
    return false;
  }

  bool get _canManageWorkspace {
    final id = _myGithubId;
    if (id == null) return false;
    return AccessControl.isWorkspaceAdmin(
      workspace: widget.workspace,
      githubId: id,
    );
  }

  bool get _canLeaveWorkspace {
    final id = _myGithubId;
    if (id == null) return false;
    return !AccessControl.isWorkspaceAdmin(
      workspace: widget.workspace,
      githubId: id,
    );
  }

  void _openInvite() {
    CustomBottomSheet.show(
      context: context,
      child: InviteMemberSheet(workspace: widget.workspace),
    );
  }

  Future<void> _confirmLeave() async {
    final auth = context.read<AuthBloc>().state;
    if (auth is! AuthenticatedState) return;
    final result = await showAlertDialog(
      context: context,
      title: 'Leave Workspace',
      description: 'Do you really want to leave from this workspace?',
    );
    if (result != true || !mounted) return;
    _leaveInProgress = true;
    context.read<WorkspaceActionBloc>().add(
      LeaveFromTheWorkspaceEvent(
        userId: '${auth.user.githubId}',
        userRole: auth.user.currentRole ?? 'member',
        workspaceId: widget.workspace.id,
        repoName: widget.workspace.repositoryName,
        gitHubUsername: auth.user.githubUsername,
      ),
    );
  }

  List<MemberEntity> _sortedMembers(List<MemberEntity> members) {
    final copy = [...members];
    copy.sort((a, b) {
      final aMe = _isMe(a);
      final bMe = _isMe(b);
      if (aMe == bMe) {
        return a.memberName.toLowerCase().compareTo(b.memberName.toLowerCase());
      }
      return aMe ? -1 : 1;
    });
    return copy;
  }

  void _openMilestones() {
    context.openWorkspaceMilestones(widget.workspace);
  }

  @override
  Widget build(BuildContext context) {
    final workspace = widget.workspace;
    final hasAvatar =
        workspace.avatarUrl != null && workspace.avatarUrl!.isNotEmpty;
    final description = workspace.description.trim();

    return BlocListener<WorkspaceActionBloc, WorkspaceActionState>(
      listener: (context, state) {
        if (state is LeftFromTheWorkspaceState) {
          if (_leaveInProgress ||
              (ModalRoute.of(context)?.isCurrent ?? false)) {
            showAppSuccess(context, 'Left workspace');
            // Leave the workspace stack entirely (info + detail), not just pop.
            context.goHome();
          }
          _leaveInProgress = false;
        } else if (state is WorkspaceActionFailure && _leaveInProgress) {
          _leaveInProgress = false;
          showAppError(context, state.error);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.pageOf(context),
        appBar: AppBar(
          backgroundColor: AppColors.cardOf(context),
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: AppColors.headingOf(context)),
            onPressed: () =>
                context.popOrGo(AppRoutePaths.workspace(widget.workspace.id)),
          ),
          title: Text(
            'Workspace info',
            style: AppTextStyles.title.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.headingOf(context),
            ),
          ),
          centerTitle: true,
        ),
        body: BlocBuilder<WatchMembersBloc, WatchMembersState>(
          builder: (context, membersState) {
            final rawMembers = membersState is MembersLoaded
                ? membersState.members
                : <MemberEntity>[];
            final members = _sortedMembers(rawMembers);
            final memberCount = members.isNotEmpty
                ? members.length
                : workspace.memberUids.length;

            return ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GitHubAppStatusCard(
                        workspaceId: workspace.id,
                        compact: true,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Material(
                        color: AppColors.cardOf(context),
                        borderRadius: AppRadius.mdBorderRadius,
                        child: GitHubAppConnectEntry(workspaceId: workspace.id),
                      ),
                    ],
                  ),
                ),
                // Identity header
                Container(
                  width: double.infinity,
                  color: AppColors.cardOf(context),
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
                  child: Column(
                    children: [
                      Container(
                        width: 112,
                        height: 112,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.pillOf(context),
                            width: 3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.accentOf(context).withValues(
                                alpha: 0.12,
                              ),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: hasAvatar
                            ? CachedNetworkImage(
                                imageUrl: workspace.avatarUrl!,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => _InitialsAvatar(
                                  initials: _initials(workspace.name),
                                ),
                                errorWidget: (context, url, error) =>
                                    _InitialsAvatar(
                                      initials: _initials(workspace.name),
                                    ),
                              )
                            : _InitialsAvatar(
                                initials: _initials(workspace.name),
                              ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        workspace.name,
                        style: AppTextStyles.heading.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppColors.headingOf(context),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Workspace · $memberCount '
                        '${memberCount == 1 ? 'member' : 'members'}'
                        '${workspace.numberOfTeams > 0 ? ' · ${workspace.numberOfTeams} '
                                  '${workspace.numberOfTeams == 1 ? 'team' : 'teams'}' : ''}',
                        style: AppTextStyles.caption.copyWith(
                          fontSize: 14,
                          color: AppColors.linkOf(context),
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (workspace.githubOrgLogin.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          '@${workspace.githubOrgLogin}',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.mutedOf(context),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                // Description
                _InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Description',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.mutedOf(context),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        description.isEmpty
                            ? 'No description added for this workspace.'
                            : description,
                        style: AppTextStyles.body.copyWith(
                          color: description.isEmpty
                              ? AppColors.mutedOf(context)
                              : AppColors.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                // Repository
                _InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Linked repository',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.mutedOf(context),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.pageOf(context),
                              borderRadius: AppRadius.smBorderRadius,
                              border: Border.all(color: AppColors.borderOf(context)),
                            ),
                            child: Icon(
                              Icons.code,
                              size: 18,
                              color: AppColors.headingOf(context),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm + 4),
                          Expanded(
                            child: Text(
                              _repoLabel,
                              style: AppTextStyles.bodyMedium.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.headingOf(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                // Milestones
                BlocBuilder<WatchMilestonesBloc, WatchMilestonesState>(
                  builder: (context, milestonesState) {
                    final active = milestonesState is WatchMilestonesLoaded
                        ? milestonesState.activeMilestone
                        : null;
                    final openCount = milestonesState is WatchMilestonesLoaded
                        ? milestonesState.openMilestones.length
                        : 0;

                    return _InfoCard(
                      child: _MilestoneSummary(
                        active: active,
                        openCount: openCount,
                        isLoading:
                            milestonesState is WatchMilestonesLoading ||
                            milestonesState is WatchMilestonesInitial,
                        onViewAll: _openMilestones,
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.sm),

                // Members
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Members',
                            style: AppTextStyles.caption.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.mutedOf(context),
                              letterSpacing: 0.2,
                            ),
                          ),
                          const Spacer(),
                          if (members.isNotEmpty)
                            Text(
                              '${members.length}',
                              style: AppTextStyles.caption.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.linkOf(context),
                              ),
                            ),
                        ],
                      ),
                      if (_canManageWorkspace) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: _openInvite,
                            icon: const Icon(
                              Icons.person_add_outlined,
                              size: 18,
                            ),
                            label: Text(
                              'Invite Member',
                              style: AppTextStyles.caption.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.linkOf(context),
                              ),
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.linkOf(context),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (membersState is MembersLoadingState)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.accentOf(context),
                      ),
                    ),
                  )
                else if (membersState is WatchMembersFailure)
                  _InfoCard(
                    child: Text(
                      failureMessage(
                        membersState.message,
                        fallback:
                            'Could not load members. Please try again.',
                      ),
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.errorOf(context),
                      ),
                    ),
                  )
                else if (members.isEmpty)
                  _InfoCard(
                    child: Text(
                      'No members yet.',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.mutedOf(context),
                      ),
                    ),
                  )
                else
                  _InfoCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (var i = 0; i < members.length; i++) ...[
                          if (i > 0)
                            const Divider(height: 1, indent: 72, endIndent: 16),
                          _WorkspaceMemberTile(
                            member: members[i],
                            isCurrentUser: _isMe(members[i]),
                          ),
                        ],
                      ],
                    ),
                  ),
                if (_canLeaveWorkspace) ...[
                  const SizedBox(height: AppSpacing.md),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: OutlinedButton.icon(
                      onPressed: _confirmLeave,
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: const Text('Leave workspace'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.errorOf(context),
                        side: BorderSide(color: AppColors.errorOf(context)),
                        minimumSize: const Size.fromHeight(44),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 40),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MilestoneSummary extends StatelessWidget {
  final MilestoneEntity? active;
  final int openCount;
  final bool isLoading;
  final VoidCallback onViewAll;

  const _MilestoneSummary({
    required this.active,
    required this.openCount,
    required this.isLoading,
    required this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    final hasActive = active != null;
    final isOverdue = active?.isOverdue ?? false;
    final progress = active?.progress ?? 0.0;
    final percent = (progress * 100).clamp(0, 100).toInt();
    final accent =
        isOverdue ? AppColors.warningOf(context) : AppColors.accentOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                hasActive
                    ? (isOverdue ? 'Overdue milestone' : 'Active milestone')
                    : 'Milestones',
                style: AppTextStyles.caption.copyWith(
                  color: isOverdue
                      ? AppColors.warningOf(context)
                      : AppColors.mutedOf(context),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
            ),
            GestureDetector(
              onTap: onViewAll,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Text(
                  'View all',
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.linkOf(context),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (isLoading)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: LinearProgressIndicator(
              color: AppColors.accentOf(context),
              backgroundColor: AppColors.borderOf(context),
            ),
          )
        else if (!hasActive)
          Text(
            openCount > 0
                ? '$openCount open milestones · tap View all'
                : 'No active milestone. Create one to track release progress.',
            style: AppTextStyles.body.copyWith(
              color: AppColors.mutedOf(context),
              height: 1.35,
            ),
          )
        else ...[
          Text(
            active!.title,
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.headingOf(context),
              fontSize: 15,
            ),
          ),
          if (active!.dueDate != null) ...[
            const SizedBox(height: 4),
            Text(
              isOverdue
                  ? 'Past due · ${DateFormat.yMMMd().format(active!.dueDate!)}'
                  : 'Due · ${DateFormat.yMMMd().format(active!.dueDate!)}',
              style: AppTextStyles.caption.copyWith(
                color: isOverdue
                    ? AppColors.warningOf(context)
                    : AppColors.mutedOf(context),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: AppColors.borderOf(context),
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '$percent%',
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            active!.openIssueCount > 0
                ? '${active!.openIssueCount} open · ${active!.closedIssueCount} closed'
                : '${active!.closedIssueCount} closed issues',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.mutedOf(context),
            ),
          ),
        ],
      ],
    );
  }
}

class _WorkspaceMemberTile extends StatelessWidget {
  final MemberEntity member;
  final bool isCurrentUser;

  const _WorkspaceMemberTile({
    required this.member,
    required this.isCurrentUser,
  });

  @override
  Widget build(BuildContext context) {
    final displayName = isCurrentUser
        ? 'You'
        : (member.memberName.isNotEmpty
              ? member.memberName
              : member.githubUsername);
    final avatarUrl = member.memberAvatarUrl;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: CircleAvatar(
        backgroundColor: AppColors.accentOf(context),
        backgroundImage: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
        child: avatarUrl.isEmpty
            ? Text(
                displayName.isNotEmpty ? displayName[0].toUpperCase() : '?',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.onAccentOf(context),
                  fontWeight: FontWeight.bold,
                ),
              )
            : null,
      ),
      title: Text(
        displayName,
        style: AppTextStyles.bodyMedium.copyWith(
          fontWeight: FontWeight.w600,
          color: AppColors.headingOf(context),
        ),
      ),
      subtitle: Text(
        '@${member.githubUsername}',
        style: AppTextStyles.caption.copyWith(
          color: AppColors.mutedOf(context),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const _InfoCard({required this.child, this.padding});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      padding: padding ?? const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: AppRadius.mdBorderRadius,
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: child,
    );
  }
}

class _InitialsAvatar extends StatelessWidget {
  final String initials;

  const _InitialsAvatar({required this.initials});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.accentOf(context),
      child: Center(
        child: Text(
          initials,
          style: AppTextStyles.title.copyWith(
            color: AppColors.onAccentOf(context),
            fontWeight: FontWeight.bold,
            fontSize: 28,
          ),
        ),
      ),
    );
  }
}

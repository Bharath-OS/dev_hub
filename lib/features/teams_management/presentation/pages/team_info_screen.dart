import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/constants/repo_roles.dart';
import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/core/utils/show_alert_dialog.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/presentation/services/team_call_starter.dart';
import 'package:dev_hub/features/calls/presentation/widgets/team_call_recipient_picker_sheet.dart';
import 'package:dev_hub/features/membership/bloc/membership_bloc.dart';
import 'package:dev_hub/features/membership/bloc/watch_team_members_bloc/watch_team_members_bloc.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/membership/presentation/member%20invitation/pages/invite_member_sheet.dart';
import 'package:dev_hub/features/teams_management/bloc/teams_bloc.dart';
import 'package:dev_hub/features/teams_management/bloc/watch_teams_bloc/watch_team_bloc.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/teams_management/presentation/widgets/team_management_bottom_sheet.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:dev_hub/shared/presentation/widgets/snack_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// WhatsApp-style group info with live team members + role/remove actions.
class TeamInfoScreen extends ConsumerStatefulWidget {
  final TeamEntity team;
  final WorkspaceEntity workspace;

  const TeamInfoScreen({
    super.key,
    required this.team,
    required this.workspace,
  });

  @override
  ConsumerState<TeamInfoScreen> createState() => _TeamInfoScreenState();
}

class _TeamInfoScreenState extends ConsumerState<TeamInfoScreen> {
  bool _ensureSelfRequested = false;
  late TeamEntity _team;

  @override
  void initState() {
    super.initState();
    _team = widget.team;
    context.read<WatchTeamMembersBloc>().add(
      WatchTeamMembersStarted(
        workspaceId: _team.workspaceId,
        teamId: _team.id.toString(),
      ),
    );
  }

  void _syncTeamFromWatch(WatchTeamState state) {
    if (state is! TeamLoaded) return;
    for (final team in state.teams) {
      if (team.id == _team.id) {
        if (team != _team) {
          setState(() => _team = team);
        }
        return;
      }
    }
  }

  Future<void> _openEditTeam() async {
    await CustomBottomSheet.show(
      context: context,
      child: TeamManagementBottomSheet(
        title: 'Update Team',
        description: 'Edit the team details.',
        orgName: _team.orgName.isNotEmpty
            ? _team.orgName
            : widget.workspace.githubOrgLogin,
        workspaceId: _team.workspaceId,
        repoFullName: _team.githubRepoFullName.isNotEmpty
            ? _team.githubRepoFullName
            : widget.workspace.repositoryName,
        isEditing: true,
        team: _team,
        currentTeamCount: 0,
      ),
    );
  }

  Future<void> _confirmDeleteTeam() async {
    final shouldDelete = await showAlertDialog(
      context: context,
      title: 'Delete Team',
      description: 'Do you really want to delete ${_team.name}?',
    );
    if (shouldDelete != true || !mounted) return;
    context.read<TeamsBloc>().add(
      DeleteTeamEvent(
        orgName: _team.orgName.isNotEmpty
            ? _team.orgName
            : widget.workspace.githubOrgLogin,
        teamSlug: _team.githubTeamSlug,
        workspaceId: _team.workspaceId,
        teamId: _team.id,
        currentTeamCount: 0,
      ),
    );
  }

  String? get _myUsername {
    final auth = context.read<AuthBloc>().state;
    if (auth is AuthenticatedState) {
      return auth.user.githubUsername;
    }
    return null;
  }

  String get _myGithubId {
    final auth = context.read<AuthBloc>().state;
    if (auth is AuthenticatedState) {
      return '${auth.user.githubId}';
    }
    return '';
  }

  bool _isMe(MemberEntity member, String? myUsername) {
    if (myUsername == null || myUsername.isEmpty) return false;
    return member.githubUsername.toLowerCase() == myUsername.toLowerCase();
  }

  bool _canManageTeam(List<MemberEntity> members) {
    return AccessControl.canManageTeam(
      workspace: widget.workspace,
      team: _team,
      githubId: _myGithubId,
      githubUsername: _myUsername,
      members: members,
    );
  }

  void _ensureSelfInTeam(List<MemberEntity> members) {
    if (_ensureSelfRequested) return;
    final auth = context.read<AuthBloc>().state;
    if (auth is! AuthenticatedState) return;
    final user = auth.user;
    if (user.githubUsername.isEmpty) return;
    final already = members.any(
      (m) =>
          m.githubUsername.toLowerCase() == user.githubUsername.toLowerCase(),
    );
    if (already) return;
    _ensureSelfRequested = true;
    context.read<MembershipBloc>().add(
      EnsureSelfOnTeamEvent(
        workspaceId: _team.workspaceId,
        teamId: _team.id.toString(),
        memberUid: '${user.githubId}',
        username: user.githubUsername,
        displayName: user.displayName,
        avatarUrl: user.avatarUrl ?? '',
        email: user.email,
        role: RepoRoles.teamLead.label,
        isTeamLead: true,
      ),
    );
  }

  List<MemberEntity> _sortedMembers(
    List<MemberEntity> members,
    String? myUsername,
  ) {
    if (myUsername == null || myUsername.isEmpty) return members;
    final copy = [...members];
    copy.sort((a, b) {
      final aMe = _isMe(a, myUsername);
      final bMe = _isMe(b, myUsername);
      if (aMe == bMe) return 0;
      return aMe ? -1 : 1;
    });
    return copy;
  }

  String _acronym(String name) {
    if (name.trim().isEmpty) return 'T';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  Future<void> _startCall(
    CallMediaType mediaType,
    List<MemberEntity> members,
  ) async {
    final auth = context.read<AuthBloc>().state;
    if (auth is! AuthenticatedState) return;
    final user = auth.user;
    final canCall = AccessControl.canInitiateTeamCall(
      workspace: widget.workspace,
      team: _team,
      githubId: '${user.githubId}',
      githubUsername: user.githubUsername,
      members: members,
    );
    if (!canCall) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Only workspace admins and team leads can start calls.',
          ),
        ),
      );
      return;
    }
    final teamName = _team.name.isNotEmpty ? _team.name : 'Team';
    final selection = await TeamCallRecipientPickerSheet.show(
      context,
      members: members,
      currentGithubUsername: user.githubUsername,
      mediaType: mediaType,
      teamName: teamName,
    );
    if (selection == null || !mounted) return;
    await TeamCallStarter.startTeamCall(
      context: context,
      ref: ref,
      workspaceId: _team.workspaceId,
      teamId: _team.id.toString(),
      teamDisplayName: teamName,
      callerFirebaseUid: user.id,
      members: members,
      mediaType: mediaType,
      selection: selection,
    );
  }

  void _openInvite(BuildContext context) {
    CustomBottomSheet.show(
      context: context,
      child: InviteMemberSheet(workspace: widget.workspace, team: _team),
    );
  }

  Future<void> _confirmRemove(MemberEntity member) async {
    final confirmed = await showAlertDialog(
      context: context,
      title: 'Remove member',
      description:
          'Remove @${member.githubUsername} from ${_team.name}? '
          'They will be removed from this team in Dev Hub.',
    );
    if (confirmed != true || !mounted) return;

    context.read<MembershipBloc>().add(
      RemoveTeamMemberEvent(
        orgName: _team.orgName.isNotEmpty
            ? _team.orgName
            : widget.workspace.githubOrgLogin,
        teamSlug: _team.githubTeamSlug,
        workspaceId: _team.workspaceId,
        teamId: _team.id.toString(),
        memberUid: member.uid,
        username: member.githubUsername,
      ),
    );
  }

  void _changeRole(MemberEntity member, RepoRoles role) {
    final orgName = _team.resolvedOwner.isNotEmpty
        ? _team.resolvedOwner
        : widget.workspace.githubOrgLogin;
    context.read<MembershipBloc>().add(
      UpdateTeamMemberRoleEvent(
        orgName: orgName,
        teamSlug: _team.githubTeamSlug,
        workspaceId: _team.workspaceId,
        teamId: _team.id.toString(),
        memberUid: member.uid,
        username: member.githubUsername,
        role: role,
        owner: orgName,
        repo: _team.resolvedRepo.isNotEmpty
            ? _team.resolvedRepo
            : widget.workspace.repositoryName.split('/').last,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = _team.name.isNotEmpty ? _team.name : 'Team';
    final color = Color(
      (name.hashCode & 0x00FFFFFF) | 0xFF000000,
    ).withValues(alpha: 0.85);

    return MultiBlocListener(
      listeners: [
        BlocListener<MembershipBloc, MembershipState>(
          listener: (context, state) {
            if (state is TeamMemberActionSuccess) {
              CustomSnackBar.show(
                context: context,
                message: state.message,
                color: AppColors.success,
              );
            } else if (state is TeamMemberActionFailure) {
              CustomSnackBar.show(
                context: context,
                message: state.message,
                color: AppColors.error,
              );
            } else if (state is InviteMemberSuccess &&
                state.failureCount == 0) {
              // Team members stream updates itself; snackbar comes from sheet.
            }
          },
        ),
        BlocListener<WatchTeamMembersBloc, WatchTeamMembersState>(
          listener: (context, state) {
            if (state is WatchTeamMembersLoaded) {
              _ensureSelfInTeam(state.members);
            }
          },
        ),
        BlocListener<WatchTeamBloc, WatchTeamState>(
          listener: (context, state) => _syncTeamFromWatch(state),
        ),
        BlocListener<TeamsBloc, TeamsState>(
          listener: (context, state) {
            if (state is TeamDeletedState) {
              // Leave team info, then chat, back to workspace hub.
              context.pop();
              if (context.mounted) context.pop();
            } else if (state is TeamFailure) {
              CustomSnackBar.show(
                context: context,
                message: state.message,
                color: AppColors.error,
              );
            }
          },
        ),
      ],
      child: BlocBuilder<WatchTeamMembersBloc, WatchTeamMembersState>(
        builder: (context, membersState) {
          final myUsername = _myUsername;
          final rawMembers = membersState is WatchTeamMembersLoaded
              ? membersState.members
              : <MemberEntity>[];
          final members = _sortedMembers(rawMembers, myUsername);
          // Prefer live list; fall back to denormalized team.memberCount.
          final memberCount = members.isNotEmpty
              ? members.length
              : _team.memberCount;
          final canManageTeam = _canManageTeam(rawMembers);
          final isBusy =
              context.watch<MembershipBloc>().state
                  is TeamMemberActionInProgress;

          return Scaffold(
            backgroundColor: AppColors.surfaceContainerLow,
            appBar: AppBar(
              backgroundColor: AppColors.cardOf(context),
              elevation: 0,
              scrolledUnderElevation: 0,
              leading: IconButton(
                icon: Icon(Icons.close, color: AppColors.headingOf(context)),
                onPressed: () => context.pop(),
              ),
              title: Text(
                'Team info',
                style: AppTextStyles.title.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.headingOf(context),
                ),
              ),
              centerTitle: true,
              actions: [
                if (canManageTeam)
                  PopupMenuButton<String>(
                    icon: Icon(
                      Icons.more_vert,
                      color: AppColors.headingOf(context),
                    ),
                    color: AppColors.cardOf(context),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.smBorderRadius,
                      side: const BorderSide(color: AppColors.border),
                    ),
                    onSelected: (option) {
                      if (option == 'edit') {
                        _openEditTeam();
                      } else if (option == 'delete') {
                        _confirmDeleteTeam();
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(
                              Icons.edit_outlined,
                              size: 18,
                              color: AppColors.headingOf(context),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Edit team',
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.headingOf(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            const Icon(
                              Icons.delete_outline,
                              size: 18,
                              color: AppColors.error,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Delete team',
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.error,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            body: Stack(
              children: [
                ListView(
                  children: [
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
                                color: AppColors.primaryFixed,
                                width: 3,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.12,
                                  ),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: CircleAvatar(
                              radius: 56,
                              backgroundColor: color,
                              backgroundImage: _team.avatarUrl.isNotEmpty
                                  ? NetworkImage(_team.avatarUrl)
                                  : null,
                              child: _team.avatarUrl.isEmpty
                                  ? Text(
                                      _acronym(name),
                                      style: AppTextStyles.heading.copyWith(
                                        color: AppColors.white,
                                        fontSize: 28,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            name,
                            style: AppTextStyles.heading.copyWith(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: AppColors.headingOf(context),
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Team · $memberCount ${memberCount == 1 ? 'member' : 'members'}',
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 14,
                              color: AppColors.surfaceTint,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _ActionButton(
                                key: const Key('entry-team-info-voice-call'),
                                icon: Icons.call_outlined,
                                label: 'Audio',
                                tooltip: 'Start voice call',
                                onTap: () =>
                                    _startCall(CallMediaType.voice, rawMembers),
                              ),
                              _ActionButton(
                                key: const Key('entry-team-info-video-call'),
                                icon: Icons.videocam_outlined,
                                label: 'Video',
                                tooltip: 'Start video call',
                                onTap: () =>
                                    _startCall(CallMediaType.video, rawMembers),
                              ),
                              if (canManageTeam)
                                _ActionButton(
                                  icon: Icons.person_add_alt_1_outlined,
                                  label: 'Invite',
                                  onTap: () => _openInvite(context),
                                ),
                              _ActionButton(
                                icon: Icons.search,
                                label: 'Search',
                                onTap: () => context.pop('search'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (_team.description.isNotEmpty) ...[
                      _InfoCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Description',
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.mutedTextColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.2,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _team.description,
                              style: AppTextStyles.body.copyWith(
                                color: AppColors.onSurfaceVariant,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    _InfoCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Linked repository',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.mutedTextColor,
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
                                  color: AppColors.surfaceContainerLow,
                                  borderRadius: AppRadius.smBorderRadius,
                                  border: Border.all(color: AppColors.border),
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
                                  _team.githubRepoFullName.isNotEmpty
                                      ? _team.githubRepoFullName
                                      : widget.workspace.repositoryName,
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
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                      child: Row(
                        children: [
                          Text(
                            'Members',
                            style: AppTextStyles.caption.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.mutedTextColor,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const Spacer(),
                          if (members.isNotEmpty)
                            Text(
                              '${members.length}',
                              style: AppTextStyles.caption.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.surfaceTint,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (membersState is WatchTeamMembersLoading)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        ),
                      )
                    else if (members.isEmpty)
                      _InfoCard(
                        child: Text(
                          canManageTeam
                              ? 'No team members yet. Tap Add to invite someone.'
                              : 'No team members yet.',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.mutedTextColor,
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
                                const Divider(
                                  height: 1,
                                  indent: 72,
                                  endIndent: 16,
                                ),
                              _MemberTile(
                                member: members[i],
                                teamId: _team.id.toString(),
                                isCurrentUser: _isMe(members[i], myUsername),
                                canManage: canManageTeam,
                                onMakeDeveloper: () => _changeRole(
                                  members[i],
                                  RepoRoles.developer,
                                ),
                                onMakeTeamLead: () =>
                                    _changeRole(members[i], RepoRoles.teamLead),
                                onRemove: () => _confirmRemove(members[i]),
                              ),
                            ],
                          ],
                        ),
                      ),
                    const SizedBox(height: 32),
                  ],
                ),
                if (isBusy)
                  const ColoredBox(
                    color: AppColors.scrimFaint,
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MemberTile extends StatelessWidget {
  final MemberEntity member;
  final String teamId;
  final bool isCurrentUser;
  final bool canManage;
  final VoidCallback onMakeDeveloper;
  final VoidCallback onMakeTeamLead;
  final VoidCallback onRemove;

  const _MemberTile({
    required this.member,
    required this.teamId,
    required this.isCurrentUser,
    required this.canManage,
    required this.onMakeDeveloper,
    required this.onMakeTeamLead,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final displayName = isCurrentUser
        ? 'You'
        : (member.memberName.isNotEmpty
              ? member.memberName
              : member.githubUsername);
    final roleLabel = member.roleForTeam(teamId);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: CircleAvatar(
        backgroundColor: AppColors.primaryFixed,
        backgroundImage: member.memberAvatarUrl.isNotEmpty
            ? NetworkImage(member.memberAvatarUrl)
            : null,
        child: member.memberAvatarUrl.isEmpty
            ? Text(
                displayName.isNotEmpty ? displayName[0].toUpperCase() : '?',
                style: const TextStyle(
                  color: AppColors.primary,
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
        style: AppTextStyles.caption.copyWith(color: AppColors.mutedTextColor),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (roleLabel != 'Developer')
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primaryFixed.withValues(alpha: 0.55),
                borderRadius: AppRadius.fullBorderRadius,
              ),
              child: Text(
                roleLabel,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.surfaceTint,
                  fontWeight: FontWeight.w600,
                  fontSize: 11,
                ),
              ),
            ),
          if (canManage && !isCurrentUser)
            PopupMenuButton<String>(
              icon: const Icon(
                Icons.more_vert,
                size: 20,
                color: AppColors.mutedTextColor,
              ),
              onSelected: (value) {
                if (value == 'developer') {
                  onMakeDeveloper();
                } else if (value == 'lead') {
                  onMakeTeamLead();
                } else if (value == 'remove') {
                  onRemove();
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'developer',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.badge_outlined, size: 20),
                    title: Text(
                      'Set as ${RepoRoles.developer.label}',
                      style: AppTextStyles.caption,
                    ),
                  ),
                ),
                PopupMenuItem(
                  value: 'lead',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.star_outline_rounded, size: 20),
                    title: Text(
                      'Set as ${RepoRoles.teamLead.label}',
                      style: AppTextStyles.caption,
                    ),
                  ),
                ),
                PopupMenuItem(
                  value: 'remove',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.person_remove_outlined,
                      size: 20,
                      color: AppColors.error,
                    ),
                    title: Text(
                      'Remove from team',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ),
              ],
            ),
        ],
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

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? tooltip;
  final VoidCallback onTap;

  const _ActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final button = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.borderOf(context)),
                color: AppColors.surfaceContainerLow,
              ),
              child: Icon(icon, color: AppColors.surfaceTint, size: 22),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: AppTextStyles.caption.copyWith(
                fontSize: 12,
                color: AppColors.surfaceTint,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

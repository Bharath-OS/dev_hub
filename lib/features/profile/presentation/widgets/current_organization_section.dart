import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/features/membership/domain/entity/invited_user_entity.dart';
import 'package:dev_hub/features/membership/presentation/member%20invitation/pages/search_user_tile.dart';
import 'package:dev_hub/features/profile/bloc/profile_bloc.dart';
import 'package:dev_hub/features/profile/domain/entitiy/org_member_preview_entity.dart';
import 'package:dev_hub/features/profile/presentation/widgets/profile_tile_item.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:dev_hub/shared/presentation/widgets/snack_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/constants/app_text_styles.dart';
import '../../../../../core/utils/show_alert_dialog.dart';

class CurrentOrganizationSection extends StatelessWidget {
  final UserEntity user;
  const CurrentOrganizationSection({super.key, required this.user});

  String get _orgName =>
      user.currentOrganizationLogin?.trim().isNotEmpty == true
      ? user.currentOrganizationLogin!
      : 'No organization selected';

  String get _roleLabel {
    final role = user.currentRole?.trim();
    if (role == null || role.isEmpty) return 'unknown';
    return role;
  }

  bool get _canInviteOrgMembers => AccessControl.isOrgAdmin(user.currentRole);

  @override
  Widget build(BuildContext context) {
    final roleBadge = _roleLabel.toUpperCase();
    final orgInitial = _orgName.isNotEmpty ? _orgName[0].toUpperCase() : 'O';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Current Organization',
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.headingOf(context),
          ),
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: () {
            context.pushChooseOrg(user);
          },
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.cardOf(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderOf(context)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.pillOf(context),
                  child: Text(
                    orgInitial,
                    style: AppTextStyles.title.copyWith(
                      color: AppColors.accentOf(context),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _orgName,
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.headingOf(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Role: $_roleLabel · Tap to switch organization',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.mutedOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.pillOf(context),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        roleBadge,
                        style: AppTextStyles.overline.copyWith(
                          color: AppColors.accentOf(context),
                        ),
                      ),
                      Icon(
                        Icons.keyboard_arrow_down,
                        size: 16,
                        color: AppColors.accentOf(context),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: AppColors.cardOf(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderOf(context)),
          ),
          child: ProfileTileItem(
            icon: Icons.groups_outlined,
            title: 'Organization Members',
            subtitle: _canInviteOrgMembers
                ? 'View members and invite people'
                : 'View organization members',
            onTap: () {
              final orgName = user.currentOrganizationLogin;

              if (orgName == null || orgName.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Select an organization first.',
                      style: AppTextStyles.bodyMedium,
                    ),
                  ),
                );
                return;
              }

              context.read<ProfileBloc>().add(LoadOrgMembers(orgName: orgName));
              CustomBottomSheet.show(
                context: context,
                child: _OrganizationMembersSheetContent(
                  orgName: orgName,
                  canInvite: _canInviteOrgMembers,
                  currentGithubUsername: user.githubUsername,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _OrganizationMembersSheetContent extends StatefulWidget {
  final String orgName;
  final bool canInvite;
  final String currentGithubUsername;

  const _OrganizationMembersSheetContent({
    required this.orgName,
    required this.canInvite,
    required this.currentGithubUsername,
  });

  @override
  State<_OrganizationMembersSheetContent> createState() =>
      _OrganizationMembersSheetContentState();
}

class _OrganizationMembersSheetContentState
    extends State<_OrganizationMembersSheetContent> {
  final List<OrgMemberPreviewEntity> _pendingMembers = [];

  /// Last successfully fetched list. Kept so that search/invitation states,
  /// which replace [ProfileState] while the invite dialog is open, do not blank
  /// out the member list underneath.
  List<OrgMemberPreviewEntity> _loadedMembers = const [];

  List<OrgMemberPreviewEntity> _membersFor(ProfileState state) {
    if (state is OrgMembersLoaded) {
      _loadedMembers = state.members;
      return state.members;
    }
    if (state is OrgMemberRemoved) {
      _loadedMembers = state.members;
      return state.members;
    }
    if (state is OrgMembersLoading || state is OrgMembersLoadFailure) {
      return const <OrgMemberPreviewEntity>[];
    }
    return _loadedMembers;
  }

  List<OrgMemberPreviewEntity> _mergeWithPending(
    List<OrgMemberPreviewEntity> loaded,
  ) {
    final seen = <String>{};
    return [
      ..._pendingMembers,
      ...loaded,
    ].where((member) => seen.add(member.githubUsername.toLowerCase())).toList();
  }

  Future<void> _openInviteDialog(List<OrgMemberPreviewEntity> loaded) async {
    if (!widget.canInvite) {
      CustomSnackBar.show(
        context: context,
        message:
            'Only organization admins can invite members. '
            'You are signed in as an organization member.',
        color: AppColors.error,
      );
      return;
    }

    final authState = context.read<AuthBloc>().state;
    final invitedBy = authState is AuthenticatedState ? authState.user.id : '';

    final invited = await showDialog<List<InvitedUserEntity>>(
      context: context,
      builder: (dialogContext) => _InviteOrganizationMemberDialog(
        orgName: widget.orgName,
        invitedBy: invitedBy,
        existingMembers: loaded,
      ),
    );
    if (invited == null || invited.isEmpty) return;

    setState(() {
      final listed = _mergeWithPending(
        loaded,
      ).map((member) => member.githubUsername.toLowerCase()).toSet();
      for (final user in invited) {
        if (!listed.add(user.username.toLowerCase())) continue;
        _pendingMembers.add(
          OrgMemberPreviewEntity(
            displayName: user.fullName.isNotEmpty
                ? user.fullName
                : user.username,
            githubUsername: user.username,
            roleLabel: 'Member',
            avatarUrl: user.avatarUrl,
          ),
        );
      }
    });
  }

  Future<void> _confirmRemove(
    OrgMemberPreviewEntity member, {
    required bool isPending,
  }) async {
    final confirmed = await showAlertDialog(
      context: context,
      title: isPending ? 'Cancel invitation?' : 'Remove member?',
      description: isPending
          ? 'Cancel the pending organization invitation for '
                '@${member.githubUsername}?'
          : 'Remove @${member.githubUsername} from ${widget.orgName} and from '
                'every workspace membership? Their repository access will be '
                'revoked.',
    );
    if (confirmed != true || !mounted) return;

    if (!widget.canInvite) {
      CustomSnackBar.show(
        context: context,
        message:
            'Only organization admins can remove members or cancel invitations.',
        color: AppColors.error,
      );
      return;
    }

    context.read<ProfileBloc>().add(
      RemoveOrgMember(
        orgName: widget.orgName,
        username: member.githubUsername,
        pendingInvitation: isPending,
      ),
    );
  }

  void _onProfileState(BuildContext context, ProfileState state) {
    if (state is OrgMemberRemoved) {
      final target = state.removedUsername.toLowerCase();
      if (_pendingMembers.any(
        (member) => member.githubUsername.toLowerCase() == target,
      )) {
        setState(() {
          _pendingMembers.removeWhere(
            (member) => member.githubUsername.toLowerCase() == target,
          );
        });
      }
      CustomSnackBar.showSuccess(
        context: context,
        message: state.pendingInvitation
            ? 'Invitation for @${state.removedUsername} was cancelled.'
            : '@${state.removedUsername} was removed from ${state.orgName}.',
      );
    } else if (state is OrgMemberRemoveFailure) {
      CustomSnackBar.show(
        context: context,
        message: state.error,
        color: AppColors.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ProfileBloc, ProfileState>(
      listener: _onProfileState,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Organization Members',
            style: AppTextStyles.title.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.headingOf(context),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'People in ${widget.orgName}',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.mutedOf(context),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          BlocBuilder<ProfileBloc, ProfileState>(
            builder: (context, state) {
              if (state is OrgMembersLoading) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.accentOf(context),
                    ),
                  ),
                );
              }

              if (state is OrgMembersLoadFailure) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Column(
                    children: [
                      Text(
                        state.error,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.mutedOf(context),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextButton(
                        onPressed: () => context.read<ProfileBloc>().add(
                          LoadOrgMembers(orgName: widget.orgName),
                        ),
                        child: Text(
                          'Retry',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.accentOf(context),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }

              final members = _mergeWithPending(_membersFor(state));
              final pendingUsernames = _pendingMembers
                  .map((member) => member.githubUsername.toLowerCase())
                  .toSet();

              if (members.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Text(
                    widget.canInvite
                        ? 'No members yet. Invite someone to get started.'
                        : 'No members to show yet.',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.mutedOf(context),
                    ),
                  ),
                );
              }

              return Column(
                children: [
                  for (int i = 0; i < members.length; i++) ...[
                    Builder(
                      builder: (context) {
                        final member = members[i];
                        final isPending = pendingUsernames.contains(
                          member.githubUsername.toLowerCase(),
                        );
                        return _OrganizationMemberRow(
                          currentGithubUsername: widget.currentGithubUsername,
                          member: member,
                          isPending: isPending,
                          onRemove: widget.canInvite
                              ? () =>
                                    _confirmRemove(member, isPending: isPending)
                              : null,
                        );
                      },
                    ),
                    if (i != members.length - 1)
                      Divider(height: 1, color: AppColors.borderOf(context)),
                  ],
                ],
              );
            },
          ),
          if (widget.canInvite) ...[
            const SizedBox(height: AppSpacing.lg),
            Builder(
              builder: (context) {
                final state = context.watch<ProfileBloc>().state;
                final loaded = _membersFor(state);
                return SizedBox(
                  width: double.infinity,
                  height: AppHeights.buttonHeight,
                  child: ElevatedButton.icon(
                    onPressed: () => _openInviteDialog(loaded),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryFillOf(context),
                      foregroundColor: AppColors.onPrimaryFillOf(context),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadius.primaryBorderRadius,
                      ),
                    ),
                    icon: Icon(
                      Icons.person_add_alt_1_rounded,
                      size: 18,
                      color: AppColors.onPrimaryFillOf(context),
                    ),
                    label: Text(
                      'Invite member',
                      style: AppTextStyles.button.copyWith(
                        color: AppColors.onPrimaryFillOf(context),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _OrganizationMemberRow extends StatelessWidget {
  final String currentGithubUsername;
  final OrgMemberPreviewEntity member;
  final bool isPending;
  final VoidCallback? onRemove;

  const _OrganizationMemberRow({
    required this.member,
    this.isPending = false,
    this.onRemove,
    required this.currentGithubUsername,
  });

  /// Organization admins cannot be removed from this sheet.
  bool get _isAdmin => member.roleLabel.toLowerCase().contains('admin');

  bool get _isCurrentUser =>
      member.githubUsername.toLowerCase() ==
      currentGithubUsername.toLowerCase();

  @override
  Widget build(BuildContext context) {
    final initial = member.displayName.isNotEmpty
        ? member.displayName[0].toUpperCase()
        : '?';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.pageOf(context),
            backgroundImage: member.avatarUrl != null
                ? NetworkImage(member.avatarUrl!)
                : null,
            child: member.avatarUrl == null
                ? Text(
                    initial,
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.accentOf(context),
                    ),
                  )
                : null,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isCurrentUser ? 'You' : member.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.headingOf(context),
                  ),
                ),
                Text(
                  '@${member.githubUsername}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.mutedOf(context),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: AppColors.pillOf(context),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              member.roleLabel.toUpperCase(),
              style: AppTextStyles.overline.copyWith(
                color: AppColors.accentOf(context),
              ),
            ),
          ),
          if (!_isAdmin && onRemove != null)
            IconButton(
              onPressed: onRemove,
              icon: Icon(
                Icons.remove_circle_outline_rounded,
                size: 20,
                color: AppColors.errorOf(context),
              ),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              splashRadius: 18,
              tooltip: isPending ? 'Cancel invitation' : 'Remove member',
            ),
        ],
      ),
    );
  }
}

class _InviteOrganizationMemberDialog extends StatefulWidget {
  final String orgName;
  final String invitedBy;
  final List<OrgMemberPreviewEntity> existingMembers;

  const _InviteOrganizationMemberDialog({
    required this.orgName,
    required this.invitedBy,
    required this.existingMembers,
  });

  @override
  State<_InviteOrganizationMemberDialog> createState() =>
      _InviteOrganizationMemberDialogState();
}

class _InviteOrganizationMemberDialogState
    extends State<_InviteOrganizationMemberDialog> {
  final TextEditingController _searchController = TextEditingController();
  final List<InvitedUserEntity> _selectedUsers = [];

  Set<String> get _unavailableUsernames => {
    ...widget.existingMembers.map(
      (member) => member.githubUsername.toLowerCase(),
    ),
    ..._selectedUsers.map((user) => user.username.toLowerCase()),
  };

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    // The bloc now debounce the search itself, so rebuild locally to show or
    // hide the results panel without waiting for the debounce to elapse.
    setState(() {});
    context.read<ProfileBloc>().add(SearchInviteCandidates(query));
  }

  void _addUser(InvitedUserEntity user) {
    setState(() {
      _selectedUsers.add(user);
      _searchController.clear();
    });
    // Clears the result list now that the search box is empty.
    context.read<ProfileBloc>().add(const SearchInviteCandidates(''));
  }

  void _removeUser(int index) {
    setState(() {
      _selectedUsers.removeAt(index);
    });
  }

  void _sendInvites() {
    if (_selectedUsers.isEmpty) return;
    context.read<ProfileBloc>().add(
      InviteMembersToOrganization(
        orgName: widget.orgName,
        invitedBy: widget.invitedBy,
        invitees: List.of(_selectedUsers),
      ),
    );
  }

  void _close() {
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileBloc, ProfileState>(
      listener: (context, state) {
        if (!mounted) return;
        if (state is OrgMembersInviteSuccess) {
          if (state.failureCount == 0) {
            CustomSnackBar.showSuccess(
              context: context,
              message:
                  'Organization invitation sent to ${state.successCount} member(s).',
            );
          } else {
            CustomSnackBar.show(
              context: context,
              message:
                  '${state.successCount} invitation(s) sent, '
                  '${state.failureCount} failed.',
              color: AppColors.error,
            );
          }
          // Hand the invited users back so the members sheet can show them as
          // pending, then close. Failed invitees are simply left out.
          Navigator.pop(context);
        } else if (state is OrgMembersInviteFailure) {
          // Nothing was delivered, so keep the dialog open to allow a retry.
          CustomSnackBar.show(
            context: context,
            message: state.message,
            color: AppColors.error,
          );
        }
      },
      builder: (context, state) {
        final isInviting = state is InvitingOrgMembers;
        final hasQuery = _searchController.text.trim().isNotEmpty;

        return Dialog(
          backgroundColor: AppColors.cardOf(context),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.lgBorderRadius),
          insetPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.lg,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Invite member',
                        style: AppTextStyles.title.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.headingOf(context),
                        ),
                      ),
                      IconButton(
                        onPressed: isInviting ? null : _close,
                        icon: Icon(
                          Icons.close_rounded,
                          color: AppColors.mutedOf(context),
                        ),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Search by GitHub username and add people to ${widget.orgName}.',
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.mutedOf(context),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'GitHub Username',
                    style: AppTextStyles.caption.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.accentOf(context),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    height: AppHeights.inputHeight,
                    child: TextField(
                      controller: _searchController,
                      onChanged: _onSearchChanged,
                      onSubmitted: _onSearchChanged,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.headingOf(context),
                      ),
                      decoration: InputDecoration(
                        hintText: 'octocat',
                        hintStyle: AppTextStyles.body.copyWith(
                          color: AppColors.mutedOf(context),
                        ),
                        prefixIcon: Padding(
                          padding: const EdgeInsets.only(
                            left: AppSpacing.md,
                            right: AppSpacing.xs,
                          ),
                          child: Center(
                            widthFactor: 1.0,
                            child: Text(
                              '@',
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.mutedOf(context),
                                fontSize: 18,
                              ),
                            ),
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.md,
                        ),
                        filled: true,
                        fillColor: AppColors.fieldOf(context),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: AppRadius.mdBorderRadius,
                          borderSide: BorderSide(
                            color: AppColors.borderOf(context),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: AppRadius.mdBorderRadius,
                          borderSide: BorderSide(
                            color: AppColors.accentOf(context),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (hasQuery) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(maxHeight: 220),
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      decoration: BoxDecoration(
                        color: AppColors.cardOf(context),
                        borderRadius: AppRadius.mdBorderRadius,
                        border: Border.all(color: AppColors.borderOf(context)),
                      ),
                      child: _buildSearchResults(state),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Selected',
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.headingOf(context),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (_selectedUsers.isEmpty)
                    Text(
                      'No users selected yet.',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.mutedOf(context),
                      ),
                    )
                  else
                    Column(
                      children: List.generate(_selectedUsers.length, (index) {
                        final user = _selectedUsers[index];
                        return _SelectedInviteeRow(
                          user: user,
                          onRemove: isInviting
                              ? null
                              : () => _removeUser(index),
                        );
                      }),
                    ),
                  const SizedBox(height: AppSpacing.lg),
                  SizedBox(
                    width: double.infinity,
                    height: AppHeights.buttonHeight,
                    child: ElevatedButton.icon(
                      onPressed: (isInviting || _selectedUsers.isEmpty)
                          ? null
                          : _sendInvites,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryFillOf(context),
                        foregroundColor: AppColors.onPrimaryFillOf(context),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: AppRadius.primaryBorderRadius,
                        ),
                      ),
                      icon: isInviting
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                color: AppColors.onPrimaryFillOf(context),
                                strokeWidth: 2,
                              ),
                            )
                          : Icon(
                              Icons.send_rounded,
                              size: 18,
                              color: AppColors.onPrimaryFillOf(context),
                            ),
                      label: Text(
                        isInviting ? 'Sending...' : 'Send invite',
                        style: AppTextStyles.button.copyWith(
                          color: AppColors.onPrimaryFillOf(context),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSearchResults(ProfileState state) {
    if (state is SearchingInviteCandidates) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.accentOf(context),
          ),
        ),
      );
    }

    if (state is InviteCandidateSearchFailure) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Text(
          state.error,
          textAlign: TextAlign.center,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.errorOf(context),
          ),
        ),
      );
    }

    if (state is InviteCandidatesFound) {
      final unavailable = _unavailableUsernames;
      final candidates = state.users
          .where((user) => !unavailable.contains(user.username.toLowerCase()))
          .toList();

      if (candidates.isEmpty) {
        return Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Text(
            'No one left to invite from these results.',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.mutedOf(context),
            ),
          ),
        );
      }

      return ListView.builder(
        shrinkWrap: true,
        itemCount: candidates.length,
        itemBuilder: (context, index) {
          final user = candidates[index];
          return SearchUserTile(user: user, onAdd: () => _addUser(user));
        },
      );
    }

    if (state is NoInviteCandidatesFound) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Text(
          'No GitHub users matched that search.',
          textAlign: TextAlign.center,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.mutedOf(context),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

class _SelectedInviteeRow extends StatelessWidget {
  final InvitedUserEntity user;
  final VoidCallback? onRemove;

  const _SelectedInviteeRow({required this.user, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: AppRadius.mdBorderRadius,
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundImage: NetworkImage(user.avatarUrl),
            backgroundColor: AppColors.pageOf(context),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  user.username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.headingOf(context),
                  ),
                ),
                Text(
                  user.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.mutedOf(context),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRemove,
            icon: Icon(
              Icons.close_rounded,
              size: 20,
              color: AppColors.mutedOf(context),
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            splashRadius: 18,
          ),
        ],
      ),
    );
  }
}

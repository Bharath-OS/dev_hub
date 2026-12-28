import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/membership/presentation/member%20invitation/pages/search_user_tile.dart';
import 'package:dev_hub/features/membership/presentation/member%20invitation/pages/selected_user_tile.dart';
import 'package:dev_hub/features/profile/bloc/profile_bloc.dart';
import 'package:dev_hub/features/profile/domain/entitiy/org_member_preview_entity.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/constants/app_text_styles.dart';
import '../../../bloc/membership_bloc.dart';
import '../../../domain/entity/invited_user_entity.dart';
import '../../../domain/invitee_username_policy.dart';

/// Main Sheet Content Widget to be passed to your global bottom sheet.
/// Pass [team] when inviting from Team Info so members join the GitHub team.
class InviteMemberSheet extends StatefulWidget {
  final WorkspaceEntity workspace;
  final TeamEntity? team;

  const InviteMemberSheet({super.key, required this.workspace, this.team});

  @override
  State<InviteMemberSheet> createState() => _InviteMemberSheetState();
}

class _InviteMemberSheetState extends State<InviteMemberSheet> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();

  // List of members added to the invitation
  final List<InvitedUserEntity> _selectedUsers = [];
  bool _grantRepoAccess = false;

  /// Last organization member list loaded by [ProfileBloc] for this workspace's
  /// organization. Cached because invitation states replace [ProfileState] while
  /// this sheet stays open.
  List<OrgMemberPreviewEntity> _loadedMembers = const [];

  Set<String> get _selectedUsernames =>
      _selectedUsers.map((user) => user.username.toLowerCase()).toSet();

  @override
  void initState() {
    super.initState();
    final orgName = widget.workspace.githubOrgLogin;
    final state = context.read<ProfileBloc>().state;
    final alreadyLoaded = state is OrgMembersLoaded && state.orgName == orgName;
    if (!alreadyLoaded && orgName.isNotEmpty) {
      context.read<ProfileBloc>().add(LoadOrgMembers(orgName: orgName));
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _messageController.dispose();
    _selectedUsers.clear();
    super.dispose();
  }

  /// Search runs entirely against the already fetched organization members, so
  /// this only rebuilds the results list. No API call is made.
  void _onSearchChanged(String query) {
    setState(() {});
  }

  // Add User to Selected List
  void _addUser(InvitedUserEntity user) {
    final login = user.username.trim().toLowerCase();
    if (login.isEmpty || _selectedUsernames.contains(login)) return;
    setState(() {
      _selectedUsers.add(user);
      _searchController.clear();
    });
  }

  // Remove User from Selected List
  void _removeUser(int index) {
    setState(() {
      _selectedUsers.removeAt(index);
    });
  }

  /// Converts an organization member into a selectable invitee. [inviteeId] is
  /// left at its default because repository access is granted by username.
  InvitedUserEntity _toInvitee(OrgMemberPreviewEntity member) {
    return InvitedUserEntity(
      username: member.githubUsername,
      fullName: member.displayName,
      avatarUrl: member.avatarUrl ?? '',
    );
  }

  /// Current signed-in GitHub login, used to hide self from the invite list.
  String? get _currentGithubUsername {
    final authState = context.read<AuthBloc>().state;
    if (authState is AuthenticatedState) {
      final login = authState.user.githubUsername.trim().toLowerCase();
      return login.isEmpty ? null : login;
    }
    return null;
  }

  /// Organization members matching the typed query, minus anyone already
  /// picked and minus the current user. An empty query returns all remaining
  /// members so the list shows everyone until a filter is entered.
  List<OrgMemberPreviewEntity> _matchingMembers(
    List<OrgMemberPreviewEntity> members,
  ) {
    final query = _searchController.text.trim().toLowerCase();
    final selected = _selectedUsernames;
    final selfLogin = _currentGithubUsername;
    return members.where((member) {
      final login = member.githubUsername.toLowerCase();
      if (login.isEmpty || selected.contains(login)) return false;
      if (selfLogin != null && login == selfLogin) return false;
      if (query.isEmpty) return true;
      return login.contains(query) ||
          member.displayName.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<MembershipBloc, MembershipState>(
      listener: (context, state) {
        if (state is InviteMemberSuccess) {
          if (state.failureCount == 0) {
            final successMessage = widget.team != null
                ? 'Added ${state.successCount} member(s) to ${widget.team!.name}.'
                : 'Added ${state.successCount} member(s) to this workspace.';
            showAppSuccessOnHost(context, successMessage);
            Navigator.pop(context);
          } else {
            setState(() {
              _selectedUsers.removeWhere(
                (user) => state.results.any(
                  (r) => r.username == user.username && r.success,
                ),
              );
            });
            final failedMessages = state.results
                .where((r) => !r.success)
                .map(
                  (r) =>
                      '${r.username}: ${failureMessage(r.message, fallback: 'Could not add member')}',
                )
                .join('\n');
            showAppError(
              context,
              null,
              message:
                  '${state.failureCount} member(s) could not be given access.\n$failedMessages',
            );
          }
        } else if (state is InviteFailureState) {
          showAppError(
            context,
            null,
            message: failureMessage(
              state.message,
              fallback: 'Could not invite members. Please try again.',
            ),
          );
        }
      },
      child: BlocBuilder<MembershipBloc, MembershipState>(
        builder: (context, state) {
          final isInviting = state is InvitingMembersState;

          // Parent [CustomBottomSheet] already scrolls and pads keyboard/safe
          // area — avoid a nested ScrollView that clips the trailing checkbox.
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              const SizedBox(height: AppSpacing.lg),

              // Organization Member Filter Field
              _buildSearchSection(),
              const SizedBox(height: AppSpacing.xs),

              // Always-visible Organization Members List
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 250),
                padding: const EdgeInsets.all(AppSpacing.xs),
                decoration: BoxDecoration(
                  color: AppColors.cardOf(context),
                  borderRadius: AppRadius.mdBorderRadius,
                  border: Border.all(color: AppColors.borderOf(context)),
                ),
                child: _buildSearchResultsContent(),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Selected Users List
              _buildSelectedUsersSection(),
              const SizedBox(height: AppSpacing.lg),

              // Optional Personal Message Text Field
              _buildMessageField(),
              const SizedBox(height: AppSpacing.xl),

              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _grantRepoAccess,
                onChanged: isInviting
                    ? null
                    : (value) =>
                          setState(() => _grantRepoAccess = value ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(
                  'Also grant GitHub repository access',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.headingOf(context),
                  ),
                ),
                subtitle: Text(
                  'Leave this off to add the person in Dev Hub only.',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.mutedOf(context),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Send Invite Primary Button
              _buildSendInviteButton(isInviting),
            ],
          );
        },
      ),
    );
  }

  /// Private function: Header layout
  Widget _buildHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Invite Member',
              style: AppTextStyles.heading.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.headingOf(context),
              ),
            ),
            IconButton(
              onPressed: () {
                Navigator.pop(context);
              },
              icon: Icon(
                Icons.close_rounded,
                color: AppColors.mutedOf(context),
              ),
              padding: EdgeInsets.zero,
              constraints: BoxConstraints(),
            ),
          ],
        ),
        SizedBox(height: AppSpacing.xs),
        Text(
          widget.team != null
              ? 'Choose people for ${widget.team!.name}. This adds them to this team in Dev Hub. GitHub repository access is separate.'
              : 'Choose people to add to this workspace in Dev Hub. GitHub repository access is separate.',
          style: AppTextStyles.bodyCompact.copyWith(
            color: AppColors.mutedOf(context),
          ),
        ),
      ],
    );
  }

  /// Private function: Organization member filter field
  Widget _buildSearchSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Search Organization Members',
          style: AppTextStyles.caption.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.accentOf(context),
          ),
        ),
        SizedBox(height: AppSpacing.sm),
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
              hintText: 'arjun',
              hintStyle: AppTextStyles.body.copyWith(
                color: AppColors.headingOf(context),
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
                    ),
                  ),
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.md,
              ),
              filled: true,
              fillColor: AppColors.cardOf(context),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppRadius.mdBorderRadius,
                borderSide: BorderSide(color: AppColors.borderOf(context)),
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
      ],
    );
  }

  /// Filters the organization member list held by [ProfileBloc].
  Widget _buildSearchResultsContent() {
    final profileState = context.watch<ProfileBloc>().state;
    final orgName = widget.workspace.githubOrgLogin;

    final isCurrentOrg =
        profileState is OrgMembersLoaded && profileState.orgName == orgName;
    if (isCurrentOrg) {
      _loadedMembers = profileState.members;
    }

    if (profileState is OrgMembersLoading) {
      return Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.accentOf(context),
          ),
        ),
      );
    }

    if (profileState is OrgMembersLoadFailure) {
      return _buildMessageWithRetry(
        'Could not load $orgName members.\n${profileState.error}',
      );
    }

    if (!isCurrentOrg && _loadedMembers.isEmpty) {
      return _buildMessageWithRetry('Organization members are not loaded yet.');
    }

    final queryRaw = _searchController.text.trim();
    if (queryRaw.isNotEmpty &&
        !InviteeUsernamePolicy.isValidGithubUsername(queryRaw)) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Text(
          'Enter a valid GitHub username (or email) to filter members.',
          textAlign: TextAlign.center,
          style: AppTextStyles.caption.copyWith(color: AppColors.mutedOf(context)),
        ),
      );
    }

    final matches = _matchingMembers(_loadedMembers);
    if (matches.isEmpty) {
      final query = queryRaw;
      final message = query.isEmpty
          ? (_loadedMembers.isEmpty
                ? 'No members found in this organization.'
                : 'All members are already selected.')
          : 'No organization members match "$query".';
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: AppTextStyles.caption.copyWith(color: AppColors.mutedOf(context)),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      itemCount: matches.length,
      itemBuilder: (context, index) {
        final invitee = _toInvitee(matches[index]);
        return SearchUserTile(user: invitee, onAdd: () => _addUser(invitee));
      },
    );
  }

  Widget _buildMessageWithRetry(String message) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.caption.copyWith(color: AppColors.errorOf(context)),
          ),
          SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: () => context.read<ProfileBloc>().add(
              LoadOrgMembers(orgName: widget.workspace.githubOrgLogin),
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

  /// Private function: Selected Users Section
  Widget _buildSelectedUsersSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Selected Users',
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.headingOf(context),
          ),
        ),
        SizedBox(height: AppSpacing.sm),
        if (_selectedUsers.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Text(
              'No users selected yet.',
              style: AppTextStyles.caption.copyWith(color: AppColors.mutedOf(context)),
            ),
          )
        else
          Column(
            children: List.generate(_selectedUsers.length, (index) {
              final user = _selectedUsers[index];
              return SelectedUserTile(
                user: user,
                onRoleChanged: (newRole) {
                  if (newRole != null) {
                    setState(() {
                      user.role = newRole;
                    });
                  }
                },
                onRemove: () => _removeUser(index),
              );
            }),
          ),
      ],
    );
  }

  /// Private function: Personal Message Input Field
  Widget _buildMessageField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: 'Personal Message ',
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.headingOf(context),
            ),
            children: [
              TextSpan(
                text: '(Optional)',
                style: AppTextStyles.bodyCompact.copyWith(
                  color: AppColors.mutedOf(context),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _messageController,
          maxLines: 3,
          maxLength: 120,
          onChanged: (text) {
            setState(() {});
          },
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.headingOf(context)),
          decoration: InputDecoration(
            hintText: 'Add a personal message...',
            hintStyle: AppTextStyles.caption.copyWith(color: AppColors.mutedOf(context)),
            contentPadding: const EdgeInsets.all(AppSpacing.md),
            filled: true,
            fillColor: AppColors.cardOf(context),
            enabledBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdBorderRadius,
              borderSide: BorderSide(color: AppColors.borderOf(context)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdBorderRadius,
              borderSide: BorderSide(
                color: AppColors.accentOf(context),
                width: 1.5,
              ),
            ),
            counterStyle: AppTextStyles.caption.copyWith(
              color: AppColors.mutedOf(context),
            ),
          ),
        ),
      ],
    );
  }

  /// Private function: Send Invite Action Button
  Widget _buildSendInviteButton(bool isInviting) {
    return SizedBox(
      width: double.infinity,
      height: AppHeights.buttonHeight,
      child: ElevatedButton.icon(
        onPressed: (isInviting || _selectedUsers.isEmpty)
            ? null
            : () {
                context.read<MembershipBloc>().add(
                  InviteMembersEvent(
                    invitees: _selectedUsers,
                    workspace: widget.workspace,
                    team: widget.team,
                    grantRepoAccess: _grantRepoAccess,
                  ),
                );
              },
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
                  strokeWidth: 2,
                  color: AppColors.onPrimaryFillOf(context),
                ),
              )
            : Icon(
                Icons.send_rounded,
                size: 18,
                color: AppColors.onPrimaryFillOf(context),
              ),
        label: Text(
          isInviting ? 'Sending...' : 'Send Invite',
          style: AppTextStyles.button.copyWith(color: AppColors.onPrimaryFillOf(context)),
        ),
      ),
    );
  }
}

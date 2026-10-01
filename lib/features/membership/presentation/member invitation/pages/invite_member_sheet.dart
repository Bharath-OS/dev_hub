import 'package:dev_hub/features/membership/presentation/member%20invitation/pages/search_user_tile.dart';
import 'package:dev_hub/features/membership/presentation/member%20invitation/pages/selected_user_tile.dart';
import 'package:dev_hub/features/profile/bloc/profile_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/shared/presentation/widgets/snack_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/constants/app_text_styles.dart';
import '../../../bloc/membership_bloc.dart';
import '../../../domain/entity/invited_user_entity.dart';

/// Main Sheet Content Widget to be passed to your global bottom sheet
class InviteMemberSheet extends StatefulWidget {
  final WorkspaceEntity _workspace;
  const InviteMemberSheet({super.key, required this._workspace});

  @override
  State<InviteMemberSheet> createState() => _InviteMemberSheetState();
}

class _InviteMemberSheetState extends State<InviteMemberSheet> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();

  // List of members added to the invitation
  final List<InvitedUserEntity> _selectedUsers = [];

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _messageController.dispose();
    _selectedUsers.clear();
    super.dispose();
  }

  // Handle Search Input Change
  void _onSearchChanged(String query) {
    setState(() {
      if (query.trim().isEmpty) {
        return;
      }
      context.read<MembershipBloc>().add(SearchUserEvent(query.trim()));
    });
  }

  // Add User to Selected List
  void _addUser(InvitedUserEntity user) {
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

  @override
  Widget build(BuildContext context) {
    return BlocListener<MembershipBloc, MembershipState>(
      listener: (context, state) {
        String message = "";
        if (state is InviteMemberSuccess) {
          if (state.failureCount == 0) {
            final hasOrgInvites = state.results.any(
              (r) => r.message?.contains("Organization invitation") ?? false,
            );
            final hasMemberAdd = state.results.any(
              (r) => r.message?.contains("Member added") ?? false,
            );

            if (hasOrgInvites && hasMemberAdd) {
              message =
                  "Invitations sent and workspace access granted successfully!";
            } else if (hasOrgInvites) {
              message = "The organization invitation is sent.";
            } else {
              message = "Member added to workspace successfully!";
            }

            CustomSnackBar.show(
              context: context,
              message: message,
              color: AppColors.success,
            );
            Navigator.pop(context);
          } else {
            _selectedUsers.removeWhere(
              (user) => state.results.any(
                (r) => r.username == user.username && r.success,
              ),
            );
            final failedMessages = state.results
                .where((r) => !r.success)
                .map((r) => '${r.username}: ${r.message}')
                .join('\n');
            message =
                "${state.failureCount} invitation(s) failed.\n$failedMessages";
            CustomSnackBar.show(
              context: context,
              message: message,
              color: AppColors.error,
            );
          }
        } else if (state is InviteFailureState) {
          message = state.message;
          CustomSnackBar.show(
            context: context,
            message: message,
            color: AppColors.error,
          );
        } else if (state is SearchFailureState) {
          message = state.error;
          CustomSnackBar.show(
            context: context,
            message: message,
            color: AppColors.error,
          );
        }
      },
      child: BlocBuilder<MembershipBloc, MembershipState>(
        builder: (context, state) {
          final isInviting = state is InvitingMembersState;

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              const SizedBox(height: AppSpacing.lg),

              // GitHub Search Field Section
              _buildSearchSection(),
              Visibility(
                visible: _showSearchResults(state),
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxHeight: 250),
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: AppRadius.mdBorderRadius,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: _buildSearchResultsContent(),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Selected Users List
              _buildSelectedUsersSection(),
              const SizedBox(height: AppSpacing.lg),

              // Optional Personal Message Text Field
              _buildMessageField(),
              const SizedBox(height: AppSpacing.xl),

              // Send Invite Primary Button
              _buildSendInviteButton(isInviting),
            ],
          );
        },
      ),
    );
  }

  /// Results are visible only while a search is running or has results, and
  /// only when the query is non-empty.
  bool _showSearchResults(MembershipState state) {
    return _searchController.text.trim().isNotEmpty &&
        (state is SearchingUsersState || state is UsersFoundState);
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
                color: AppColors.onSurface,
              ),
            ),
            IconButton(
              onPressed: () {
                Navigator.pop(context);
              },
              icon: const Icon(
                Icons.close_rounded,
                color: AppColors.onSurfaceVariant,
              ),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Invite a developer to join this workspace.',
          style: AppTextStyles.body.copyWith(
            color: AppColors.secondary,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  /// Private function: GitHub Search Field with Non-blocking Floating Popup Stack
  Widget _buildSearchSection() {
    return BlocBuilder<MembershipBloc, MembershipState>(
      builder: (context, state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'GitHub Username',
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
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
                  color: AppColors.onSurface,
                ),
                decoration: InputDecoration(
                  hintText: 'arjun',
                  hintStyle: AppTextStyles.body.copyWith(
                    color: AppColors.onSurface,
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
                          color: AppColors.onSurfaceVariant,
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
                  fillColor: AppColors.surfaceContainerLowest,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: AppRadius.mdBorderRadius,
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: AppRadius.mdBorderRadius,
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Search results rendered as a list.
  Widget _buildSearchResultsContent() {
    return BlocBuilder<MembershipBloc, MembershipState>(
      builder: (context, state) {
        if (state is SearchingUsersState) {
          return const Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
          );
        } else if (state is UsersFoundState) {
          final users = _withoutExistingOrgMembers(context, state.users);
          if (users.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(
                _searchController.text.trim().isEmpty
                    ? 'Search by GitHub username to find people.'
                    : 'No one left to invite from these results.',
                textAlign: TextAlign.center,
                style: AppTextStyles.caption.copyWith(color: AppColors.outline),
              ),
            );
          }
          return ListView.builder(
            shrinkWrap: true,
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              return SearchUserTile(user: user, onAdd: () => _addUser(user));
            },
          );
        }
        return const SizedBox.shrink();
      },
    );
  }

  /// Organization members are already fetched by [ProfileBloc], so reuse that
  /// list instead of hitting the organization members API again. Only applied
  /// when the fetched list belongs to this workspace's organization.
  List<InvitedUserEntity> _withoutExistingOrgMembers(
    BuildContext context,
    List<InvitedUserEntity> users,
  ) {
    final profileState = context.watch<ProfileBloc>().state;
    if (profileState is! OrgMembersLoaded) return users;
    if (profileState.orgName != widget._workspace.githubOrgLogin) return users;

    final existing = profileState.members
        .map((member) => member.githubUsername.toLowerCase())
        .toSet();
    return users
        .where((user) => !existing.contains(user.username.toLowerCase()))
        .toList();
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
            color: AppColors.onSurface,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (_selectedUsers.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Text(
              'No users selected yet.',
              style: AppTextStyles.caption.copyWith(color: AppColors.outline),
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
              color: AppColors.onSurface,
            ),
            children: [
              TextSpan(
                text: '(Optional)',
                style: AppTextStyles.body.copyWith(
                  color: AppColors.secondary,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _messageController,
          maxLines: 3,
          maxLength: 120,
          onChanged: (text) {
            setState(() {});
          },
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.onSurface),
          decoration: InputDecoration(
            hintText: 'Add a personal message...',
            hintStyle: AppTextStyles.body.copyWith(color: AppColors.outline),
            contentPadding: const EdgeInsets.all(AppSpacing.md),
            filled: true,
            fillColor: AppColors.surfaceContainerLowest,
            enabledBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdBorderRadius,
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdBorderRadius,
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.5,
              ),
            ),
            counterStyle: AppTextStyles.caption.copyWith(
              color: AppColors.outline,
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
                    workspace: widget._workspace,
                  ),
                );
              },
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.primaryBorderRadius,
          ),
        ),
        icon: isInviting
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  color: AppColors.onPrimary,
                  strokeWidth: 2,
                ),
              )
            : const Icon(
                Icons.send_rounded,
                size: 18,
                color: AppColors.onPrimary,
              ),
        label: Text(
          isInviting ? 'Sending...' : 'Send Invite',
          style: AppTextStyles.button,
        ),
      ),
    );
  }
}

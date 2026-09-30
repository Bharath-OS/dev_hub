import 'package:dev_hub/features/membership/domain/entity/invited_user_entity.dart';
import 'package:dev_hub/features/membership/presentation/member%20invitation/pages/search_user_tile.dart';
import 'package:dev_hub/features/profile/presentation/widgets/profile_tile_item.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:flutter/material.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/constants/app_text_styles.dart';

class CurrentOrganizationSection extends StatelessWidget {
  const CurrentOrganizationSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Current Organization',
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.onSurface,
          ),
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: () {
            // TODO: Add backend logic for switching/viewing current organization
            print('Clicked: Current Organization Card');
          },
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.primaryFixed,
                  child: Text(
                    'O',
                    style: AppTextStyles.title.copyWith(
                      color: AppColors.primary,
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
                        'Organization1',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Role: admin Status: active',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primaryFixed,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'ADMIN',
                        style: AppTextStyles.overline.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                      const Icon(
                        Icons.keyboard_arrow_down,
                        size: 16,
                        color: AppColors.primary,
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
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: ProfileTileItem(
            icon: Icons.groups_outlined,
            title: 'Organization Members',
            subtitle: 'View members and invite people',
            onTap: () {
              CustomBottomSheet.show(
                context: context,
                child: const _OrganizationMembersSheetContent(),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _OrgMemberPreview {
  final String displayName;
  final String githubUsername;
  final String roleLabel;
  final String? avatarUrl;

  const _OrgMemberPreview({
    required this.displayName,
    required this.githubUsername,
    required this.roleLabel,
    this.avatarUrl,
  });
}

class _OrganizationMembersSheetContent extends StatefulWidget {
  const _OrganizationMembersSheetContent();

  @override
  State<_OrganizationMembersSheetContent> createState() =>
      _OrganizationMembersSheetContentState();
}

class _OrganizationMembersSheetContentState
    extends State<_OrganizationMembersSheetContent> {
  final List<_OrgMemberPreview> _members = [
    const _OrgMemberPreview(
      displayName: 'You',
      githubUsername: 'admin',
      roleLabel: 'Admin',
    ),
    const _OrgMemberPreview(
      displayName: 'Alex Rivera',
      githubUsername: 'alexr',
      roleLabel: 'Member',
    ),
    const _OrgMemberPreview(
      displayName: 'Sam Chen',
      githubUsername: 'samchen',
      roleLabel: 'Member',
    ),
  ];

  Future<void> _openInviteDialog() async {
    final invited = await showDialog<List<InvitedUserEntity>>(
      context: context,
      builder: (dialogContext) => const _InviteOrganizationMemberDialog(),
    );
    if (invited == null || invited.isEmpty) return;

    setState(() {
      for (final user in invited) {
        final alreadyListed = _members.any(
          (member) =>
              member.githubUsername.toLowerCase() ==
              user.username.toLowerCase(),
        );
        if (alreadyListed) continue;
        _members.add(
          _OrgMemberPreview(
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

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Organization Members',
          style: AppTextStyles.title.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'People in Organization1',
          style: AppTextStyles.caption,
        ),
        const SizedBox(height: AppSpacing.md),
        if (_members.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Text(
              'No members yet. Invite someone to get started.',
              style: AppTextStyles.caption.copyWith(color: AppColors.outline),
            ),
          )
        else
          Column(
            children: [
              for (int i = 0; i < _members.length; i++) ...[
                _OrganizationMemberRow(member: _members[i]),
                if (i != _members.length - 1)
                  const Divider(height: 1, color: AppColors.border),
              ],
            ],
          ),
        const SizedBox(height: AppSpacing.lg),
        SizedBox(
          width: double.infinity,
          height: AppHeights.buttonHeight,
          child: ElevatedButton.icon(
            onPressed: _openInviteDialog,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: AppRadius.primaryBorderRadius,
              ),
            ),
            icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
            label: Text('Invite member', style: AppTextStyles.button),
          ),
        ),
      ],
    );
  }
}

class _OrganizationMemberRow extends StatelessWidget {
  final _OrgMemberPreview member;

  const _OrganizationMemberRow({required this.member});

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
            backgroundColor: AppColors.surfaceContainerLow,
            backgroundImage: member.avatarUrl != null
                ? NetworkImage(member.avatarUrl!)
                : null,
            child: member.avatarUrl == null
                ? Text(
                    initial,
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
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
                  member.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
                Text(
                  '@${member.githubUsername}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.outline,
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
              color: AppColors.primaryFixed,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              member.roleLabel.toUpperCase(),
              style: AppTextStyles.overline.copyWith(
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InviteOrganizationMemberDialog extends StatefulWidget {
  const _InviteOrganizationMemberDialog();

  @override
  State<_InviteOrganizationMemberDialog> createState() =>
      _InviteOrganizationMemberDialogState();
}

class _InviteOrganizationMemberDialogState
    extends State<_InviteOrganizationMemberDialog> {
  static final List<InvitedUserEntity> _searchableUsers = [
    InvitedUserEntity(
      inviteeId: 1,
      username: 'octocat',
      fullName: 'The Octocat',
      avatarUrl: 'https://avatars.githubusercontent.com/u/583231?v=4',
    ),
    InvitedUserEntity(
      inviteeId: 2,
      username: 'torvalds',
      fullName: 'Linus Torvalds',
      avatarUrl: 'https://avatars.githubusercontent.com/u/1024025?v=4',
    ),
    InvitedUserEntity(
      inviteeId: 3,
      username: 'gaearon',
      fullName: 'Dan Abramov',
      avatarUrl: 'https://avatars.githubusercontent.com/u/810438?v=4',
    ),
  ];

  final TextEditingController _searchController = TextEditingController();
  final List<InvitedUserEntity> _selectedUsers = [];
  List<InvitedUserEntity> _results = [];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    final trimmed = query.trim().toLowerCase();
    setState(() {
      if (trimmed.isEmpty) {
        _results = [];
        return;
      }
      _results = _searchableUsers.where((user) {
        final alreadySelected = _selectedUsers.any(
          (selected) => selected.username == user.username,
        );
        if (alreadySelected) return false;
        return user.username.toLowerCase().contains(trimmed) ||
            user.fullName.toLowerCase().contains(trimmed);
      }).toList();
    });
  }

  void _addUser(InvitedUserEntity user) {
    setState(() {
      _selectedUsers.add(user);
      _searchController.clear();
      _results = [];
    });
  }

  void _removeUser(int index) {
    setState(() {
      _selectedUsers.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.lgBorderRadius,
      ),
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
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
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
                'Search by GitHub username and add people to this organization.',
                style: AppTextStyles.body.copyWith(
                  color: AppColors.secondary,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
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
                    hintText: 'octocat',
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
              if (_results.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxHeight: 220),
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: AppRadius.mdBorderRadius,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _results.length,
                    itemBuilder: (context, index) {
                      final user = _results[index];
                      return SearchUserTile(
                        user: user,
                        onAdd: () => _addUser(user),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              Text(
                'Selected',
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (_selectedUsers.isEmpty)
                Text(
                  'No users selected yet.',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.outline,
                  ),
                )
              else
                Column(
                  children: List.generate(_selectedUsers.length, (index) {
                    final user = _selectedUsers[index];
                    return _SelectedInviteeRow(
                      user: user,
                      onRemove: () => _removeUser(index),
                    );
                  }),
                ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                height: AppHeights.buttonHeight,
                child: ElevatedButton.icon(
                  onPressed: _selectedUsers.isEmpty
                      ? null
                      : () => Navigator.pop(context, List.of(_selectedUsers)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.primaryBorderRadius,
                    ),
                  ),
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: Text('Send invite', style: AppTextStyles.button),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectedInviteeRow extends StatelessWidget {
  final InvitedUserEntity user;
  final VoidCallback onRemove;

  const _SelectedInviteeRow({
    required this.user,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: AppRadius.mdBorderRadius,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundImage: NetworkImage(user.avatarUrl),
            backgroundColor: AppColors.surfaceContainerLow,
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
                    color: AppColors.onSurface,
                  ),
                ),
                Text(
                  user.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.outline,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRemove,
            icon: const Icon(
              Icons.close_rounded,
              size: 20,
              color: AppColors.onSurfaceVariant,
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

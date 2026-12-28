import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/membership/data/model/member_model.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class WorkspaceMembersSection extends StatelessWidget {
  final WorkspaceEntity workspace;
  final List<MemberEntity> members;

  const WorkspaceMembersSection({
    super.key,
    required this.workspace,
    required this.members,
  });

  @override
  Widget build(BuildContext context) {
    final authState = context.read<AuthBloc>().state;
    final currentUser = authState is AuthenticatedState ? authState.user : null;
    final displayMembers = _withCurrentUser(currentUser);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Members',
              style: AppTextStyles.title.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.headingOf(context),
              ),
            ),
            if (displayMembers.isNotEmpty)
              Text(
                '${displayMembers.length}',
                style: AppTextStyles.caption.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.accentOf(context),
                ),
              ),
          ],
        ),
        SizedBox(height: AppSpacing.sm),

        if (displayMembers.isEmpty)
          Text(
            'No members yet.',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.mutedOf(context),
            ),
          )
        else
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: displayMembers.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(width: AppSpacing.sm + 4),
              itemBuilder: (context, index) {
                final member = displayMembers[index];
                final showYou =
                    currentUser != null && _isCurrentUser(member, currentUser);
                return _MemberAvatarTile(member: member, showYou: showYou);
              },
            ),
          ),
      ],
    );
  }

  /// Ensures the current viewer is listed, synthesizing an entry when they are
  /// part of the workspace but have no member document yet (e.g. the admin).
  List<MemberEntity> _withCurrentUser(UserEntity? currentUser) {
    if (currentUser == null) return members;
    if (members.any((member) => _isCurrentUser(member, currentUser))) {
      return members;
    }
    final isWorkspaceMember =
        workspace.memberUids.contains(currentUser.id) ||
        workspace.memberUids.contains('${currentUser.githubId}');
    if (!isWorkspaceMember) return members;
    return [
      ...members,
      MemberModel(
        uid: '${currentUser.githubId}',
        workspaceId: workspace.id,
        memberName: currentUser.displayName.isEmpty
            ? currentUser.githubUsername
            : currentUser.displayName,
        githubUsername: currentUser.githubUsername,
        memberEmail: currentUser.email,
        memberAvatarUrl: currentUser.avatarUrl ?? '',
        role: 'Workspace Admin',
        invitedBy: null,
        joinedAt: workspace.createdAt,
      ),
    ];
  }

  bool _isCurrentUser(MemberEntity member, UserEntity currentUser) {
    return member.uid == '${currentUser.githubId}' ||
        member.githubUsername.toLowerCase() ==
            currentUser.githubUsername.toLowerCase();
  }
}

class _MemberAvatarTile extends StatelessWidget {
  final MemberEntity member;
  final bool showYou;

  const _MemberAvatarTile({required this.member, required this.showYou});

  @override
  Widget build(BuildContext context) {
    final avatarUrl = member.memberAvatarUrl;
    final name = showYou
        ? 'You'
        : (member.memberName.isEmpty
              ? member.githubUsername
              : member.memberName);
    final initial = _initialOf(name);

    return SizedBox(
      width: 64,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.primaryFillOf(context),
            backgroundImage: avatarUrl.isNotEmpty
                ? NetworkImage(avatarUrl)
                : null,
            child: avatarUrl.isEmpty
                ? Text(
                    initial,
                    style: AppTextStyles.title.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onPrimaryFillOf(context),
                    ),
                  )
                : null,
          ),
          SizedBox(height: 6),
          Text(
            name,
            style: AppTextStyles.caption.copyWith(
              fontSize: 12,
              fontWeight: showYou ? FontWeight.bold : FontWeight.w500,
              color: showYou
                  ? AppColors.accentOf(context)
                  : AppColors.mutedOf(context),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  String _initialOf(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    return trimmed.substring(0, 1).toUpperCase();
  }
}

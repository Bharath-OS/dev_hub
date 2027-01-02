import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/core/utils/entity_initials.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/features/membership/bloc/watch_members_bloc/watch_members_bloc.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/workspace/domain/announcement_posting.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/providers/workspace_update_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Read-only announcement membership plus the admin posting choice.
class AnnouncementInfoScreen extends ConsumerStatefulWidget {
  final WorkspaceEntity workspace;
  final String githubId;

  const AnnouncementInfoScreen({
    super.key,
    required this.workspace,
    required this.githubId,
  });

  @override
  ConsumerState<AnnouncementInfoScreen> createState() =>
      _AnnouncementInfoScreenState();
}

class _AnnouncementInfoScreenState extends ConsumerState<AnnouncementInfoScreen> {
  late AnnouncementPosting _posting;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _posting = widget.workspace.announcementPosting;
    context.read<WatchMembersBloc>().add(
      WatchAllMembersEvent(widget.workspace.id),
    );
  }

  bool get _isAdmin => isWorkspaceAnnouncementAdmin(
    githubId: widget.githubId,
    adminId: widget.workspace.adminId,
    adminUids: widget.workspace.adminUids,
  );

  Future<void> _select(AnnouncementPosting next) async {
    if (!_isAdmin || _saving || next == _posting) return;
    setState(() => _saving = true);
    final result = await ref.read(updateWorkspaceUseCaseProvider)(
      WorkspaceParams(id: widget.workspace.id, announcementPosting: next.wireName),
    );
    if (!mounted) return;
    result.fold(
      (failure) {
        setState(() => _saving = false);
        showAppError(
          context,
          failureMessage(
            failure,
            fallback: 'Could not update who can post. Please try again.',
          ),
        );
      },
      (_) => setState(() {
        _posting = next;
        _saving = false;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final heading = AppColors.headingOf(context);
    return Scaffold(
      key: const Key('announcement-info'),
      backgroundColor: AppColors.pageOf(context),
      appBar: AppBar(
        title: const Text('Announcement info'),
        backgroundColor: AppColors.cardOf(context),
      ),
      body: BlocBuilder<WatchMembersBloc, WatchMembersState>(
        builder: (context, state) {
          final members = state is MembersLoaded &&
                  !state.isForOtherWorkspace(widget.workspace.id)
              ? state.members
              : <MemberEntity>[];
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Text(
                widget.workspace.name,
                style: AppTextStyles.title.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: heading,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${members.length} ${members.length == 1 ? 'member' : 'members'}',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.mutedOf(context),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Who can post',
                style: AppTextStyles.title.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: heading,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final option in AnnouncementPosting.values)
                ListTile(
                  key: Key('announcement-posting-${option.wireName}'),
                  enabled: _isAdmin && !_saving,
                  onTap: _isAdmin && !_saving ? () => _select(option) : null,
                  title: Text(option.label),
                  trailing: Icon(
                    _posting == option
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: _posting == option
                        ? AppColors.accentOf(context)
                        : AppColors.mutedOf(context),
                  ),
                ),
              if (!_isAdmin)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Text(
                    'Only workspace admins can change who posts.',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.mutedOf(context),
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Members',
                style: AppTextStyles.title.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: heading,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (state is MembersLoadingState)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (members.isEmpty)
                Text(
                  'Workspace members appear here automatically.',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.mutedOf(context),
                  ),
                )
              else
                for (final member in members)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      child: Text(
                        entityInitials(
                          member.memberName.isNotEmpty
                              ? member.memberName
                              : member.githubUsername,
                        ),
                      ),
                    ),
                    title: Text(
                      member.memberName.isNotEmpty
                          ? member.memberName
                          : member.githubUsername,
                    ),
                    subtitle: member.githubUsername.isEmpty
                        ? null
                        : Text('@${member.githubUsername}'),
                  ),
            ],
          );
        },
      ),
    );
  }
}

import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:material_ui/material_ui.dart';

class TeamCallRecipientSelection {
  final TeamCallInviteMode inviteMode;
  final List<MemberEntity> selectedMembers;

  const TeamCallRecipientSelection({
    required this.inviteMode,
    required this.selectedMembers,
  });
}

class TeamCallRecipientPickerSheet extends StatefulWidget {
  final List<MemberEntity> members;
  final String currentGithubUsername;
  final CallMediaType mediaType;
  final String teamName;

  const TeamCallRecipientPickerSheet({
    super.key,
    required this.members,
    required this.currentGithubUsername,
    required this.mediaType,
    required this.teamName,
  });

  static Future<TeamCallRecipientSelection?> show(
    BuildContext context, {
    required List<MemberEntity> members,
    required String currentGithubUsername,
    required CallMediaType mediaType,
    required String teamName,
  }) {
    return showModalBottomSheet<TeamCallRecipientSelection>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => TeamCallRecipientPickerSheet(
        members: members,
        currentGithubUsername: currentGithubUsername,
        mediaType: mediaType,
        teamName: teamName,
      ),
    );
  }

  @override
  State<TeamCallRecipientPickerSheet> createState() =>
      _TeamCallRecipientPickerSheetState();
}

class _TeamCallRecipientPickerSheetState
    extends State<TeamCallRecipientPickerSheet> {
  TeamCallInviteMode _mode = TeamCallInviteMode.oneToOne;
  final Set<String> _selectedIds = {};

  List<MemberEntity> get _peers => widget.members
      .where(
        (m) =>
            m.githubUsername.toLowerCase() !=
            widget.currentGithubUsername.toLowerCase(),
      )
      .toList();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mediaLabel =
        widget.mediaType == CallMediaType.video ? 'video' : 'voice';

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.lg,
          right: AppSpacing.lg,
          bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.lg,
          top: AppSpacing.sm,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Start $mediaLabel call',
              style: AppTextStyles.title.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SegmentedButton<TeamCallInviteMode>(
              segments: const [
                ButtonSegment(
                  value: TeamCallInviteMode.entireTeam,
                  label: Text('Team'),
                ),
                ButtonSegment(
                  value: TeamCallInviteMode.selectedMembers,
                  label: Text('Select'),
                ),
                ButtonSegment(
                  value: TeamCallInviteMode.oneToOne,
                  label: Text('1:1'),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (selected) {
                if (selected.isEmpty) return;
                setState(() => _mode = selected.first);
              },
            ),
            const SizedBox(height: 8),
            if (_mode == TeamCallInviteMode.entireTeam)
              Text(
                'Ring all other members in ${widget.teamName}',
                style: AppTextStyles.caption.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            if (_mode == TeamCallInviteMode.selectedMembers ||
                _mode == TeamCallInviteMode.oneToOne) ...[
              const SizedBox(height: 8),
              if (_peers.isEmpty)
                Text(
                  'No other members in this team yet.',
                  style: AppTextStyles.caption.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              else
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.35,
                  ),
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final member in _peers)
                        CheckboxListTile(
                          value: _selectedIds.contains(member.uid),
                          onChanged: (checked) {
                            setState(() {
                              if (_mode == TeamCallInviteMode.oneToOne) {
                                _selectedIds
                                  ..clear()
                                  ..add(member.uid);
                              } else if (checked == true) {
                                _selectedIds.add(member.uid);
                              } else {
                                _selectedIds.remove(member.uid);
                              }
                            });
                          },
                          title: Text(member.memberName),
                          subtitle: Text(
                            member.githubUsername,
                            style: AppTextStyles.caption,
                          ),
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                        ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: _canStart ? _submit : null,
              child: const Text('Start call'),
            ),
          ],
        ),
      ),
    );
  }

  bool get _canStart {
    if (_mode == TeamCallInviteMode.entireTeam) return _peers.isNotEmpty;
    return _selectedIds.isNotEmpty;
  }

  void _submit() {
    if (_mode == TeamCallInviteMode.entireTeam) {
      Navigator.of(context).pop(
        TeamCallRecipientSelection(
          inviteMode: TeamCallInviteMode.entireTeam,
          selectedMembers: _peers,
        ),
      );
      return;
    }
    final picked =
        _peers.where((m) => _selectedIds.contains(m.uid)).toList(growable: false);
    if (picked.isEmpty) return;
    Navigator.of(context).pop(
      TeamCallRecipientSelection(
        inviteMode: _mode == TeamCallInviteMode.oneToOne
            ? TeamCallInviteMode.oneToOne
            : TeamCallInviteMode.selectedMembers,
        selectedMembers: picked,
      ),
    );
  }
}
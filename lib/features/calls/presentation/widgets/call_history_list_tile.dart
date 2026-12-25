import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/calls/domain/call_history_presenter.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

class CallHistoryListTile extends StatelessWidget {
  final TeamCallEntity call;
  final String selfUid;
  final DateFormat timeFormat;
  final String? teamLabel;

  const CallHistoryListTile({
    super.key,
    required this.call,
    required this.selfUid,
    required this.timeFormat,
    this.teamLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final direction = callDirectionLabel(call, selfUid);
    final outcome = callOutcomeLabel(call, selfUid);
    final duration = callDurationSubtitle(call);
    final participants = participantsLabel(call);

    final subtitleParts = <String>[
      direction,
      outcome,
      ?duration,
    ].whereType<String>().toList();

    return ListTile(
      leading: Icon(
        call.mediaType == CallMediaType.video
            ? Icons.videocam_outlined
            : Icons.call_outlined,
        color: theme.colorScheme.primary,
      ),
      title: Text(
        call.callerName.trim().isNotEmpty ? call.callerName : 'Unknown caller',
        style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (participants.isNotEmpty)
            Text(
              participants,
              style: AppTextStyles.caption,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          Text(
            subtitleParts.join(' · '),
            style: AppTextStyles.caption.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (teamLabel != null && teamLabel!.trim().isNotEmpty)
            Text(
              teamLabel!,
              style: AppTextStyles.caption.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
        ],
      ),
      isThreeLine: true,
      trailing: Text(
        timeFormat.format(call.createdAt),
        style: AppTextStyles.caption.copyWith(color: theme.colorScheme.outline),
      ),
    );
  }
}

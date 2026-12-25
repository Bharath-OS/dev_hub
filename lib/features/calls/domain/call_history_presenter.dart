import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';

String callDirectionLabel(TeamCallEntity call, String selfUid) {
  return call.callerUid == selfUid ? 'Outgoing' : 'Incoming';
}

String participantsLabel(TeamCallEntity call) {
  final names = <String>{};
  if (call.callerName.trim().isNotEmpty) {
    names.add(call.callerName.trim());
  }
  if (!call.isGroupCall && call.calleeName.trim().isNotEmpty) {
    names.add(call.calleeName.trim());
  } else {
    for (final name in call.inviteeNames) {
      if (name.trim().isNotEmpty) names.add(name.trim());
    }
  }
  return names.join(', ');
}

String callOutcomeLabel(TeamCallEntity call, String selfUid) {
  switch (call.status) {
    case TeamCallStatus.missed:
      return 'Missed';
    case TeamCallStatus.declined:
      return 'Declined';
    case TeamCallStatus.ringing:
      return 'Ringing';
    case TeamCallStatus.accepted:
      return 'Answered';
    case TeamCallStatus.ended:
      final answered =
          call.answeredAt != null || (call.durationSeconds ?? 0) > 0;
      if (answered) return 'Answered';
      if (call.callerUid == selfUid) return 'No answer';
      return 'Missed';
  }
}

String formatCallDuration(int? seconds) {
  if (seconds == null || seconds <= 0) return '';
  final minutes = seconds ~/ 60;
  final remaining = seconds % 60;
  if (minutes > 0) {
    return '${minutes}m ${remaining}s';
  }
  return '${remaining}s';
}

String? callDurationSubtitle(TeamCallEntity call) {
  final formatted = formatCallDuration(call.durationSeconds);
  return formatted.isEmpty ? null : formatted;
}

import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/calls/presentation/widgets/team_call_recipient_picker_sheet.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TeamCallStarter {
  static Future<void> startTeamCall({
    required BuildContext context,
    required WidgetRef ref,
    required String workspaceId,
    required String teamId,
    required String teamDisplayName,
    required String callerFirebaseUid,
    required List<MemberEntity> members,
    required CallMediaType mediaType,
    required TeamCallRecipientSelection selection,
  }) async {
    final permissions = ref.read(callPermissionsServiceProvider);
    final result = await permissions.ensureForCall(mediaType);
    if (!context.mounted) return;
    if (!result.granted) {
      final needsCamera = mediaType == CallMediaType.video;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.permanentlyDenied
                ? 'Enable microphone${needsCamera ? ' and camera' : ''} in system settings to place calls.'
                : needsCamera
                ? 'Microphone and camera permission are required for video calls.'
                : 'Microphone permission is required for calls.',
          ),
        ),
      );
      return;
    }

    final githubIds = selection.selectedMembers.map((m) => m.uid).toList();
    String? singleDisplay;
    if (selection.inviteMode == TeamCallInviteMode.oneToOne &&
        selection.selectedMembers.length == 1) {
      final m = selection.selectedMembers.first;
      singleDisplay = m.memberName.isNotEmpty ? m.memberName : m.githubUsername;
    }

    final repo = ref.read(teamCallRepositoryProvider);
    final startResult = await repo.startOutgoingCall(
      workspaceId: workspaceId,
      teamId: teamId,
      mediaType: mediaType,
      inviteMode: selection.inviteMode,
      teamDisplayName: teamDisplayName,
      calleeGithubIds: githubIds,
      calleeDisplayName: singleDisplay,
    );

    if (!context.mounted) return;

    await startResult.fold(
      (failure) async {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(failure.message)));
      },
      (call) async {
        await context.openOutgoingCall(
          call: call,
          localFirebaseUid: callerFirebaseUid,
        );
      },
    );
  }

  static Future<void> openIncoming({
    required BuildContext context,
    required TeamCallEntity call,
    required String localFirebaseUid,
  }) {
    return context.openIncomingCall(
      call: call,
      localFirebaseUid: localFirebaseUid,
    );
  }
}

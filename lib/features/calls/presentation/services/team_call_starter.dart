import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/domain/failures/start_team_call_failure.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/calls/presentation/screens/incoming_call_screen.dart';
import 'package:dev_hub/features/calls/presentation/screens/outgoing_call_screen.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TeamCallStarter {
  static Future<void> startOneToOne({
    required BuildContext context,
    required WidgetRef ref,
    required String workspaceId,
    required String teamId,
    required String callerFirebaseUid,
    required String callerDisplayName,
    required MemberEntity callee,
    required CallMediaType mediaType,
  }) async {
    final permissions = ref.read(callPermissionsServiceProvider);
    final result = await permissions.ensureForCall(mediaType);
    if (!context.mounted) return;
    if (!result.granted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.permanentlyDenied
                ? 'Enable microphone${mediaType == CallMediaType.video ? ' and camera' : ''} in system settings to place calls.'
                : 'Microphone permission is required for calls.',
          ),
        ),
      );
      return;
    }

    final calleeLabel = callee.memberName.isNotEmpty
        ? callee.memberName
        : callee.githubUsername;

    final repo = ref.read(teamCallRepositoryProvider);
    final startResult = await repo.startOutgoingCall(
      workspaceId: workspaceId,
      teamId: teamId,
      calleeGithubId: callee.uid,
      calleeDisplayName: calleeLabel,
      mediaType: mediaType,
    );

    if (!context.mounted) return;

    await startResult.fold(
      (failure) async {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_messageForFailure(failure, calleeLabel))),
        );
      },
      (call) async {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => OutgoingCallScreen(
              call: call,
              localFirebaseUid: callerFirebaseUid,
            ),
          ),
        );
      },
    );
  }

  static String _messageForFailure(
    StartTeamCallFailure failure,
    String calleeDisplayName,
  ) {
    if (failure is CalleeNotOnAppFailure) {
      return failure.message;
    }
    return failure.message;
  }

  static Future<void> openIncoming({
    required BuildContext context,
    required TeamCallEntity call,
    required String localFirebaseUid,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => IncomingCallScreen(
          call: call,
          localFirebaseUid: localFirebaseUid,
        ),
      ),
    );
  }
}
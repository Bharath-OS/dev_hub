import 'package:dev_hub/core/config/agora_config.dart';
import 'package:dev_hub/features/calls/data/agora_call_engine_impl.dart';
import 'package:dev_hub/features/calls/data/audioplayers_call_ringtone_service.dart';
import 'package:dev_hub/features/calls/domain/call_ringtone_service.dart';
import 'package:dev_hub/features/calls/data/datasource/agora_token_datasource.dart';
import 'package:dev_hub/features/calls/data/datasource/start_team_call_datasource.dart';
import 'package:dev_hub/features/calls/data/datasource/team_call_firestore_datasource.dart';
import 'package:dev_hub/features/calls/data/repository/team_call_repository_impl.dart';
import 'package:dev_hub/features/calls/domain/call_engine.dart';
import 'package:dev_hub/features/calls/domain/call_session_controller.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/domain/call_history_merge.dart';
import 'package:dev_hub/features/calls/domain/combine_latest_lists.dart';
import 'package:dev_hub/features/calls/presentation/services/call_permissions_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final teamCallDatasourceProvider = Provider<TeamCallFirestoreDatasource>(
  (ref) => TeamCallFirestoreDatasourceImpl(),
);

final startTeamCallDatasourceProvider = Provider<StartTeamCallDatasource>(
  (ref) => StartTeamCallDatasourceImpl(),
);

final teamCallRepositoryProvider = Provider<TeamCallRepository>(
  (ref) => TeamCallRepository(
    ref.watch(teamCallDatasourceProvider),
    ref.watch(startTeamCallDatasourceProvider),
  ),
);

final agoraTokenDatasourceProvider = Provider<AgoraTokenDatasource>(
  (ref) => AgoraTokenDatasourceImpl(),
);

final callPermissionsServiceProvider = Provider<CallPermissionsService>(
  (ref) => CallPermissionsService(),
);

final callRingtoneServiceProvider = Provider<CallRingtoneService>((ref) {
  final service = AudioplayersCallRingtoneService();
  ref.onDispose(() => service.dispose());
  return service;
});

final callEngineFactoryProvider = Provider<CallEngine Function()>((ref) {
  return () => AgoraCallEngineImpl();
});

class ActiveCallKey {
  final String workspaceId;
  final String teamId;
  final String callId;

  const ActiveCallKey({
    required this.workspaceId,
    required this.teamId,
    required this.callId,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ActiveCallKey &&
          workspaceId == other.workspaceId &&
          teamId == other.teamId &&
          callId == other.callId;

  @override
  int get hashCode => Object.hash(workspaceId, teamId, callId);
}

final activeTeamCallProvider = StreamProvider.autoDispose
    .family<TeamCallEntity?, ActiveCallKey>((ref, key) {
      final repo = ref.watch(teamCallRepositoryProvider);
      return repo.watchCall(
        TeamCallEntity(
          id: key.callId,
          workspaceId: key.workspaceId,
          teamId: key.teamId,
          channelName: '',
          callerUid: '',
          callerName: '',
          calleeUid: '',
          calleeName: '',
          mediaType: CallMediaType.voice,
          status: TeamCallStatus.ringing,
          createdAt: DateTime.fromMillisecondsSinceEpoch(0),
        ),
      );
    });

final callHistoryProvider = StreamProvider.autoDispose
    .family<List<TeamCallEntity>, TeamCallHistoryKey>((ref, key) {
      final repo = ref.watch(teamCallRepositoryProvider);
      return repo.watchCallHistory(
        workspaceId: key.workspaceId,
        teamId: key.teamId,
        participantUid: key.participantUid,
      );
    });

class UserAggregatedCallHistoryKey {
  final String participantUid;
  final List<TeamCallHistoryKey> teamKeys;
  final int limit;

  const UserAggregatedCallHistoryKey({
    required this.participantUid,
    required this.teamKeys,
    this.limit = 50,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserAggregatedCallHistoryKey &&
          participantUid == other.participantUid &&
          limit == other.limit &&
          _listEquals(teamKeys, other.teamKeys);

  @override
  int get hashCode =>
      Object.hash(participantUid, limit, Object.hashAll(teamKeys));
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

final userAggregatedCallHistoryProvider = StreamProvider.autoDispose
    .family<List<TeamCallEntity>, UserAggregatedCallHistoryKey>((ref, key) {
      if (key.teamKeys.isEmpty) {
        return Stream.value(const []);
      }
      final repo = ref.watch(teamCallRepositoryProvider);
      final streams = key.teamKeys
          .map(
            (tk) => repo.watchCallHistory(
              workspaceId: tk.workspaceId,
              teamId: tk.teamId,
              participantUid: key.participantUid,
            ),
          )
          .toList();
      return combineLatestLists<TeamCallEntity>(
        streams,
        merge: (lists) => mergeCallHistories(lists, limit: key.limit),
      );
    });

class TeamCallHistoryKey {
  final String workspaceId;
  final String teamId;
  final String participantUid;

  const TeamCallHistoryKey({
    required this.workspaceId,
    required this.teamId,
    required this.participantUid,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TeamCallHistoryKey &&
          workspaceId == other.workspaceId &&
          teamId == other.teamId &&
          participantUid == other.participantUid;

  @override
  int get hashCode => Object.hash(workspaceId, teamId, participantUid);
}

final callSessionControllerProvider =
    Provider.autoDispose<CallSessionController>((ref) {
      final engine = ref.watch(callEngineFactoryProvider)();
      ref.onDispose(() => engine.dispose());
      return CallSessionController(engine);
    });

String get effectiveAgoraAppId => AgoraConfig.appId;

class IncomingCallKey {
  final String workspaceId;
  final String teamId;
  final String calleeUid;

  const IncomingCallKey({
    required this.workspaceId,
    required this.teamId,
    required this.calleeUid,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IncomingCallKey &&
          workspaceId == other.workspaceId &&
          teamId == other.teamId &&
          calleeUid == other.calleeUid;

  @override
  int get hashCode => Object.hash(workspaceId, teamId, calleeUid);
}

final incomingTeamCallsProvider = StreamProvider.autoDispose
    .family<List<TeamCallEntity>, IncomingCallKey>((ref, key) {
      return ref
          .watch(teamCallRepositoryProvider)
          .watchIncomingRinging(
            workspaceId: key.workspaceId,
            teamId: key.teamId,
            calleeUid: key.calleeUid,
          );
    });

/// Retry policy for the app-wide incoming call listener.
///
/// A denied or unindexed query gets one delayed retry, which covers the short
/// window after sign-in when Firestore can reject valid credentials. Further
/// retries would only repeat the same rejection.
Duration? incomingCallsRetry(int retryCount, Object error) {
  final text = error.toString().toLowerCase();
  final rejected =
      text.contains('permission-denied') ||
      text.contains('permission_denied') ||
      text.contains('failed-precondition') ||
      text.contains('failed_precondition');
  if (rejected) return retryCount == 0 ? const Duration(seconds: 3) : null;
  return ProviderContainer.defaultRetry(retryCount, error);
}

/// App-wide ringing calls for the signed-in user (collection group).
final globalIncomingRingingCallsProvider = StreamProvider.autoDispose
    .family<List<TeamCallEntity>, String>((ref, calleeUid) {
      if (calleeUid.isEmpty) return Stream.value(const []);
      return ref
          .watch(teamCallRepositoryProvider)
          .watchIncomingRingingForUser(calleeUid);
    }, retry: incomingCallsRetry);

/// Non-null while any call UI (outgoing / incoming / in-call) is open.
class CallUiOccupationNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void occupy(String callId) => state = callId;

  void clearIf(String callId) {
    // Safe when scheduled from dispose after ProviderScope tears down.
    if (!ref.mounted) return;
    if (state == callId) state = null;
  }
}

final callUiOccupationProvider =
    NotifierProvider<CallUiOccupationNotifier, String?>(
      CallUiOccupationNotifier.new,
    );

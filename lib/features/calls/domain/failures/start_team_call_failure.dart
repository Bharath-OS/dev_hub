import 'package:dev_hub/core/errors/failures.dart';

sealed class StartTeamCallFailure extends Failure {
  StartTeamCallFailure(super.message);
}

final class CalleeNotOnAppFailure extends StartTeamCallFailure {
  final String calleeDisplayName;

  CalleeNotOnAppFailure(this.calleeDisplayName)
      : super('$calleeDisplayName hasn\'t joined dev_hub yet, so you can\'t call them');
}

final class SelfCallFailure extends StartTeamCallFailure {
  SelfCallFailure() : super('You cannot call yourself.');
}

final class NotTeamMemberFailure extends StartTeamCallFailure {
  NotTeamMemberFailure() : super('You are not allowed to start a call in this team.');
}

final class NotAuthorizedToCallFailure extends StartTeamCallFailure {
  NotAuthorizedToCallFailure()
      : super('Only workspace admins and team leads can start calls.');
}

final class NoInviteesOnAppFailure extends StartTeamCallFailure {
  NoInviteesOnAppFailure()
      : super('None of the selected teammates have signed into dev_hub yet.');
}

final class CalleeNotOnTeamFailure extends StartTeamCallFailure {
  CalleeNotOnTeamFailure()
      : super('That teammate is not on this team.');
}

final class StartTeamCallRemoteFailure extends StartTeamCallFailure {
  StartTeamCallRemoteFailure([super.message = 'Could not start the call. Try again.']);
}
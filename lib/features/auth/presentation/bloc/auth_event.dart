part of 'auth_bloc.dart';

@immutable
sealed class AuthEvent {}

final class AuthSignUp extends AuthEvent {}

final class AuthOrgVerification extends AuthEvent {
  final UserEntity user;
  AuthOrgVerification(this.user);
}

final class AuthCheckSession extends AuthEvent {}

final class AuthUpdateOrganization extends AuthEvent {
  final UserEntity user;
  final   GitHubOrgInfo selectedOrg;
  AuthUpdateOrganization({required this.user, required this.selectedOrg});
}

final class AuthLogOut extends AuthEvent{
  // final UserEntity user;
  // AuthLogOut({required this.user});
}

/// Patches local Auth user fields after profile edits without a full re-fetch.
/// Does not replace GitHub identity fields — only displayName / avatarUrl.
final class AuthLocalProfilePatched extends AuthEvent {
  final String? displayName;
  final String? avatarUrl;

  AuthLocalProfilePatched({this.displayName, this.avatarUrl});
}

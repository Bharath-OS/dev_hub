part of 'teams_bloc.dart';

sealed class TeamsEvent extends Equatable {
  const TeamsEvent();
}

final class CreateTeamEvent extends TeamsEvent {
  final String workspaceId;
  final String orgName;
  final String teamName;
  final String? description;
  final String repoFullName;
  final int? repoId;
  final Privacy? privacy;
  final Permission? permission;
  final int currentTeamCount;
  final String? creatorGithubId;
  final String? creatorUsername;
  final String? creatorDisplayName;
  final String? creatorAvatarUrl;
  final String? creatorEmail;
  final XFile? avatarFile;

  const CreateTeamEvent({
    required this.orgName,
    required this.teamName,
    required this.repoFullName,
    this.repoId,
    this.description,
    this.privacy,
    this.permission,
    required this.workspaceId,
    this.currentTeamCount = 0,
    this.creatorGithubId,
    this.creatorUsername,
    this.creatorDisplayName,
    this.creatorAvatarUrl,
    this.creatorEmail,
    this.avatarFile,
  });

  @override
  List<Object?> get props => [
    orgName,
    teamName,
    repoFullName,
    repoId,
    privacy,
    permission,
    description,
    workspaceId,
    currentTeamCount,
    creatorGithubId,
    creatorUsername,
    creatorDisplayName,
    creatorAvatarUrl,
    creatorEmail,
    avatarFile,
  ];
}

final class DeleteTeamEvent extends TeamsEvent {
  final String orgName;
  final String teamSlug;
  final String workspaceId;
  final int teamId;
  final int currentTeamCount;
  const DeleteTeamEvent({
    required this.orgName,
    required this.teamSlug,
    required this.workspaceId,
    required this.teamId,
    required this.currentTeamCount,
  });

  @override
  List<Object?> get props => [orgName, teamSlug, workspaceId, teamId,currentTeamCount];
}

final class UpdateTeamEvent extends TeamsEvent {
  final String? orgName;
  final String? teamSlug;
  final String? teamName;
  final String? teamDescription;
  final Privacy? privacy;
  final Permission? permission;
  final TeamEntity originalTeamEntity;
  final XFile? avatarFile;

  const UpdateTeamEvent({
    this.orgName,
    this.teamSlug,
    this.teamName,
    this.teamDescription,
    this.privacy,
    this.permission,
    required this.originalTeamEntity,
    this.avatarFile,
  });

  @override
  List<Object?> get props => [
    orgName,
    teamSlug,
    teamName,
    teamDescription,
    privacy,
    permission,
    avatarFile,
  ];
}

final class GetATeamByName extends TeamsEvent {
  final String orgName;
  final String teamSlug;
  const GetATeamByName({required this.orgName, required this.teamSlug});

  @override
  List<Object?> get props => [orgName, teamSlug];
}

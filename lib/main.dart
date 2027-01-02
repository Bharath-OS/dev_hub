import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/core/constants/api_endpoints.dart';
import 'package:dev_hub/core/constants/local_storage_keys.dart';
import 'package:dev_hub/features/auth/domain/usecases/auth_usecases/auth_logout_usecase.dart';
import 'package:dev_hub/features/membership/bloc/membership_bloc.dart';
import 'package:dev_hub/features/membership/data/data%20source/remote/membership_firestore_datasource_impl.dart';
import 'package:dev_hub/features/membership/data/data%20source/remote/membership_github_datasource_impl.dart';
import 'package:dev_hub/features/membership/data/data%20source/remote/repo_collaborator_datasource.dart';
import 'package:dev_hub/features/membership/data/repository/membership_repository_impl.dart';
import 'package:dev_hub/features/membership/bloc/watch_team_members_bloc/watch_team_members_bloc.dart';
import 'package:dev_hub/features/membership/domain/usecases/ensure_local_team_member_usecase.dart';
import 'package:dev_hub/features/membership/domain/usecases/get_team_members_usecase.dart';
import 'package:dev_hub/features/membership/domain/usecases/add_repo_collaborator_usecase.dart';
import 'package:dev_hub/features/membership/domain/usecases/invite_member_to_workspace_usecase.dart';
import 'package:dev_hub/features/membership/domain/usecases/remove_team_member_usecase.dart';
import 'package:dev_hub/features/membership/domain/usecases/search_users_usecase.dart';
import 'package:dev_hub/features/membership/domain/usecases/update_team_member_role_usecase.dart';
import 'package:dev_hub/features/profile/bloc/profile_bloc.dart';
import 'package:dev_hub/features/profile/data/datasource/github_organization_datasource.dart';
import 'package:dev_hub/features/profile/data/datasource/profile_org_invitation_datasource.dart';
import 'package:dev_hub/features/profile/data/datasource/profile_remote_datasource.dart';
import 'package:dev_hub/features/profile/data/repository/user_profile_repository_impl.dart';
import 'package:dev_hub/features/profile/domain/usecase/edit_user_details_usecase.dart';
import 'package:dev_hub/features/profile/domain/usecase/get_org_members_usecase.dart';
import 'package:dev_hub/features/profile/domain/usecase/invite_member_to_organization_use_case.dart';
import 'package:dev_hub/features/profile/domain/usecase/remove_org_member_usecase.dart';
import 'package:dev_hub/features/profile/domain/usecase/update_personal_info_usecase.dart';
import 'package:dev_hub/features/chat/data/datasource/chat_firestore_datasource.dart';
import 'package:dev_hub/features/chat/data/repository/chat_repository_impl.dart';
import 'package:dev_hub/features/chat/domain/usecases/send_media_message_usecase.dart';
import 'package:dev_hub/features/chat/domain/usecases/send_text_message_usecase.dart';
import 'package:dev_hub/features/chat/domain/usecases/watch_messages_usecase.dart';
import 'package:dev_hub/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:dev_hub/features/chat/presentation/providers/chat_providers.dart';
import 'package:dev_hub/features/workspace/presentation/providers/workspace_update_provider.dart';
import 'package:dev_hub/core/bootstrap/app_chrome_bootstrap.dart';
import 'package:dev_hub/core/bootstrap/push_bootstrap.dart';
import 'package:dev_hub/features/media/data/media_data_sources.dart';
import 'package:dev_hub/features/media/data/repository/media_repository_impl.dart';
import 'package:dev_hub/features/media/domain/usecases/cancel_voice_recording_usecase.dart';
import 'package:dev_hub/features/media/domain/usecases/open_document_usecase.dart';
import 'package:dev_hub/features/media/domain/usecases/pick_document_usecase.dart';
import 'package:dev_hub/features/media/domain/usecases/pick_image_usecase.dart';
import 'package:dev_hub/features/media/domain/usecases/start_voice_recording_usecase.dart';
import 'package:dev_hub/features/media/domain/usecases/stop_voice_recording_usecase.dart';
import 'package:dev_hub/features/media/domain/usecases/upload_media_usecase.dart';
import 'package:dev_hub/features/media/presentation/bloc/media_bloc.dart';
import 'package:dev_hub/features/milestone/bloc/watch_milestones_bloc/watch_milestones_bloc.dart';
import 'package:dev_hub/features/milestone/data/datasource/milestone_firestore_datasource.dart';
import 'package:dev_hub/features/milestone/data/repository/milestone_repository_impl.dart';
import 'package:dev_hub/features/milestone/domain/usecases/milestone_usecases.dart';
import 'package:dev_hub/features/milestone/providers/milestones_provider.dart';
import 'package:dev_hub/features/milestone/providers/repo_permission_provider.dart';
import 'package:dev_hub/features/task_management/data/datasource/issue_github_datasource.dart';
import 'package:dev_hub/features/task_management/data/datasource/issue_remote_datasource.dart';
import 'package:dev_hub/features/task_management/data/datasource/task_activity_datasource.dart';
import 'package:dev_hub/features/task_management/data/repository/issue_repository_impl.dart';
import 'package:dev_hub/features/task_management/domain/usecases/issue_usecases.dart';
import 'package:dev_hub/features/task_management/domain/usecases/transition_task_status_usecase.dart';
import 'package:dev_hub/features/task_management/providers/my_tasks_provider.dart';
import 'package:dev_hub/features/task_management/providers/live_task_provider.dart';
import 'package:dev_hub/features/task_management/providers/task_activity_provider.dart';
import 'package:dev_hub/features/workspace/data/datasource/workspace_announcement_datasource.dart';
import 'package:dev_hub/features/workspace/data/repository/workspace_announcement_repository_impl.dart';
import 'package:dev_hub/features/workspace/domain/usecases/workspace_announcement_usecases.dart';
import 'package:dev_hub/features/stakeholders/data/datasource/stakeholder_datasource.dart';
import 'package:dev_hub/features/stakeholders/data/datasource/stakeholder_invite_delivery_datasource.dart';
import 'package:dev_hub/features/stakeholders/data/datasource/stakeholder_profile_datasource.dart';
import 'package:dev_hub/features/stakeholders/data/repository/stakeholder_repository_impl.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/invite_stakeholders_usecase.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/reinvite_stakeholder_usecase.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/watch_stakeholders_usecase.dart';
import 'package:dev_hub/features/stakeholders/presentation/providers/stakeholders_providers.dart';
import 'package:dev_hub/features/workspace/presentation/providers/workspace_card_stats_provider.dart';
import 'package:dev_hub/features/github_app/data/datasource/github_app_firestore_datasource.dart';
import 'package:dev_hub/features/github_app/data/datasource/github_app_remote_datasource.dart';
import 'package:dev_hub/features/github_app/data/repository/github_app_repository_impl.dart';
import 'package:dev_hub/features/github_app/domain/usecases/github_app_usecases.dart';
import 'package:dev_hub/features/github_app/presentation/providers/github_app_providers.dart';
import 'package:dev_hub/features/workspace/presentation/providers/workspace_hub_providers.dart';
import 'package:dev_hub/features/task_management/providers/tasks_provider.dart';
import 'package:dev_hub/features/teams_management/bloc/teams_bloc.dart';
import 'package:dev_hub/features/teams_management/bloc/watch_teams_bloc/watch_team_bloc.dart';
import 'package:dev_hub/features/teams_management/data/datasource/teams_remote_data_source_impl.dart';
import 'package:dev_hub/features/teams_management/data/repository/teams_repository_impl.dart';
import 'package:dev_hub/features/teams_management/domain/usecases/delete_team_use_case.dart';
import 'package:dev_hub/features/teams_management/domain/usecases/get_teams_use_case.dart';
import 'package:dev_hub/features/membership/bloc/watch_members_bloc/watch_members_bloc.dart';
import 'package:dev_hub/features/membership/domain/usecases/get_workspace_members_usecase.dart';
import 'package:dev_hub/features/workspace/bloc/repository_bloc.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_action_bloc/workspace_action_bloc.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/data/Datasource/github_workspace_datasource.dart';
import 'package:dev_hub/features/workspace/data/Datasource/workspace_datasource.dart';
import 'package:dev_hub/features/workspace/data/repository/workspace_repository_impl.dart';
import 'package:dev_hub/features/workspace/domain/usecases/workspace_usecases.dart';
import 'package:dev_hub/firebase_options.dart';
import 'package:dev_hub/shared/data/datasources/local/secure_storage_impl.dart';
import 'package:dev_hub/shared/data/datasources/local/token_manager.dart';
import 'package:dev_hub/shared/data/datasources/media_data_source.dart';
import 'package:dev_hub/shared/data/datasources/remote/dio_client.dart';
import 'package:dev_hub/shared/data/datasources/remote/firestore_service.dart';
import 'package:dev_hub/shared/data/datasources/remote/github_api_data_source.dart';
import 'package:dev_hub/shared/data/datasources/remote/supabase_storage_data_source.dart';
import 'package:dev_hub/shared/data/repository/shared_repository_impl.dart';
import 'package:dev_hub/shared/domain/usecase/select_profile_picture_use_case.dart';
import 'package:dev_hub/features/notifications/presentation/providers/notification_providers.dart';
import 'package:dev_hub/shared/services/fcm_token_service.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'features/auth/data/datasource/local/auth_local_database_impl.dart';
import 'features/auth/data/datasource/remote/auth_remote_data_source.dart';
import 'features/auth/data/datasource/remote/auth_remote_database_impl.dart';
import 'features/auth/data/repository/auth_repository_impl.dart';
import 'features/auth/data/repository/org_repository_impl.dart';
import 'features/auth/domain/usecases/auth_usecases/auth_usecase.dart';
import 'features/auth/domain/usecases/auth_usecases/check_log_in_usecase.dart';
import 'features/auth/domain/usecases/auth_usecases/get_current_user_usecase.dart';
import 'features/auth/domain/usecases/org_usecases/fetch_user_orgs_usecase.dart';
import 'features/auth/domain/usecases/org_usecases/update_organization_usecase.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/core/routing/app_router_host.dart';
import 'features/teams_management/domain/usecases/create_team_usecase.dart';
import 'features/teams_management/domain/usecases/update_team_use_case.dart';

void main() async {
  //Supabase initialization
  await Supabase.initialize(
    url: 'https://moosrzzikbvfdkdvhoqa.supabase.co',
    publishableKey: 'sb_publishable_i4R6TdJe0o1EiERFY3MvHg_vze0ut5F',
  );

  final storage = FlutterSecureStorage(
    // aOptions: AndroidOptions.biometric(enforceBiometrics: true)
  );
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  configurePushMessaging();
  final rootNavigatorKey = GlobalKey<NavigatorState>();
  await configureAppChrome();
  final dio = Dio();
  final firestoreInstance = FirebaseFirestore.instance;
  final localDatabase = SecureStorageImpl(storage);

  //manages token across the app.
  final tokenManager = TokenManager(
    localDatabaseService: localDatabase,
    keys: LocalStorageKeys(),
  );

  final apiClient = DioClient(
    dio: dio,
    baseURL: "https://api.github.com",
    tokenManager: tokenManager,
  );

  final githubApiDataSource = GithubApiDataSource(client: apiClient);
  final membershipGitHubDataSource = MembershipGithubDatasourceImpl(
    apiClient: apiClient,
    tokenManager: tokenManager,
    apiEndpoints: ApiEndpoints(),
  );

  final remoteDatabase = AuthRemoteDatabaseImpl(
    FirestoreService(firestoreInstance),
  );

  final workspaceRemoteDatabase = WorkspaceDatasourceImpl(
    firestoreService: FirestoreService(firestoreInstance),
  );

  final membershipRemoteDatabase = MembershipFirestoreDatasourceImpl(
    firestoreService: FirestoreService(firestoreInstance),
  );

  final localDatabaseImpl = AuthLocalDatabaseImpl(
    db: localDatabase,
    keys: LocalStorageKeys(),
  );

  final authRepository = AuthRepositoryImpl(
    remoteDB: remoteDatabase,
    authService: AuthenticationImpl(FirebaseAuth.instance, githubApiDataSource),
    localDB: localDatabaseImpl,
    firebaseAuth: FirebaseAuth.instance,
    tokenManager: tokenManager,
    fcmTokenService: FcmTokenService(),
  );

  final orgRepository = OrgRepositoryImpl(
    githubApiDataSource: githubApiDataSource,
    remoteDB: remoteDatabase,
    localDB: localDatabaseImpl,
    tokenManager: tokenManager,
  );

  final workspaceRepository = WorkspaceRepositoryImpl(
    dataSource: workspaceRemoteDatabase,
    githubApiService: GithubWorkspaceDataSourceImpl(
      apiClient: apiClient,
      apiEndpoints: ApiEndpoints(),
    ),
    storageDataSource: SupabaseStorageDataSourceImpl(
      Supabase.instance.client.storage,
    ),
    tokenManager: tokenManager,
    teamsRemoteDataSource: TeamsRemoteDataSourceImpl(
      FirestoreService(firestoreInstance),
    ),
    membershipDatabaseService: membershipRemoteDatabase,
    membershipGitHubService: membershipGitHubDataSource,
  );

  final membershipRepository = MembershipRepositoryImpl(
    gitHubApiService: membershipGitHubDataSource,
    remoteDatabaseService: membershipRemoteDatabase,
    collaboratorDatasource: RepoCollaboratorDatasourceImpl(),
  );

  final profileRepository = UserProfileRepositoryImpl(
    remoteDataSource: ProfileRemoteDataSourceImpl(FirebaseAuth.instance),
    remoteDatabase: remoteDatabase,
    githubOrganizationDataSource: GithubOrganizationDatasourceImpl(
      apiClient: apiClient,
      apiEndpoints: ApiEndpoints(),
    ),
    profileOrgInvitationDataSource: ProfileOrgInvitationDatasourceImpl(
      firestoreService: FirestoreService(firestoreInstance),
    ),
    mediaStorageDataSource: SupabaseStorageDataSourceImpl(
      Supabase.instance.client.storage,
    ),
    membershipFirestoreDataSource: membershipRemoteDatabase,
  );
  final sharedRepository = SharedRepositoryImpl(
    dataSource: MediaDataSourceImpl(ImagePicker()),
  );

  final teamsRepository = TeamsRepositoryImpl(
    remoteDataSource: TeamsRemoteDataSourceImpl(
      FirestoreService(firestoreInstance),
    ),
    workspaceDataSource: workspaceRemoteDatabase,
    membershipFirestore: membershipRemoteDatabase,
    storageDataSource: SupabaseStorageDataSourceImpl(
      Supabase.instance.client.storage,
    ),
  );

  final milestoneFirestoreDatasource = MilestoneFirestoreDatasourceImpl(
    FirestoreService(firestoreInstance),
    firestore: firestoreInstance,
  );
  final milestoneRepository = MilestoneRepositoryImpl(
    remoteDatasource: milestoneFirestoreDatasource,
  );
  final createMilestoneUseCase = CreateMilestoneUseCase(milestoneRepository);
  final updateMilestoneUseCase = UpdateMilestoneUseCase(milestoneRepository);
  final deleteMilestoneUseCase = DeleteMilestoneUseCase(milestoneRepository);
  final getMilestonesUseCase = GetMilestonesUseCase(milestoneRepository);
  final watchMilestonesUseCase = WatchMilestonesUseCase(milestoneRepository);
  final adjustMilestoneCountsUseCase = AdjustMilestoneCountsUseCase(
    milestoneRepository,
  );
  final getRepoPermissionUseCase = GetRepoPermissionUseCase(
    membershipGitHubDataSource.getUserRepoPermission,
  );

  final issueGithubDatasource = IssueGithubDatasourceImpl();
  final issueRemoteDatasource = IssueRemoteDatasourceImpl(
    FirestoreService(firestoreInstance),
    firestore: firestoreInstance,
  );
  final taskActivityDatasource = TaskActivityDatasourceImpl(
    firestore: firestoreInstance,
  );
  final chatRepository = ChatRepositoryImpl(
    remoteDatasource: ChatFirestoreDatasourceImpl(firestore: firestoreInstance),
  );
  final issueRepository = IssueRepositoryImpl(
    issueRemoteDatasource: issueRemoteDatasource,
    issueGithubDatasource: issueGithubDatasource,
    milestoneRepository: milestoneRepository,
    activityDatasource: taskActivityDatasource,
    chatRepository: chatRepository,
  );
  final createIssueUseCase = CreateIssueUseCase(issueRepository);
  final updateIssueUseCase = UpdateIssueUseCase(issueRepository);
  final transitionTaskStatusUseCase = TransitionTaskStatusUseCase(
    issueRepository,
  );
  final deleteIssueUseCase = DeleteIssueUseCase(issueRepository);
  final getIssueUseCase = GetIssueUseCase(issueRepository);
  final getAllIssuesUseCase = GetAllIssuesUseCase(issueRepository);
  final getAssignedIssuesUseCase = GetAssignedIssuesUseCase(issueRepository);

  final watchMessagesUseCase = WatchMessagesUseCase(chatRepository);
  final sendTextMessageUseCase = SendTextMessageUseCase(chatRepository);
  final sendMediaMessageUseCase = SendMediaMessageUseCase(chatRepository);

  final mediaDataSources = createMediaDataSourceBundle(
    storage: Supabase.instance.client.storage,
  );
  final mediaRepository = MediaRepositoryImpl(
    imagePickerDataSource: mediaDataSources.imagePickerDataSource,
    compressorDataSource: mediaDataSources.compressorDataSource,
    documentDataSource: mediaDataSources.documentDataSource,
    fileOpenerDataSource: mediaDataSources.fileOpenerDataSource,
    voiceRecorderDataSource: mediaDataSources.voiceRecorderDataSource,
    uploadDataSource: mediaDataSources.uploadDataSource,
  );
  final pickImageUseCase = PickImageUseCase(mediaRepository);
  final pickDocumentUseCase = PickDocumentUseCase(mediaRepository);
  final startVoiceRecordingUseCase = StartVoiceRecordingUseCase(
    mediaRepository,
  );
  final stopVoiceRecordingUseCase = StopVoiceRecordingUseCase(mediaRepository);
  final cancelVoiceRecordingUseCase = CancelVoiceRecordingUseCase(
    mediaRepository,
  );
  final uploadMediaUseCase = UploadMediaUseCase(mediaRepository);
  final openDocumentUseCase = OpenDocumentUseCase(mediaRepository);

  final authUseCase = AuthUseCase(authRepository);
  final fetchUserOrgsUseCase = FetchUserOrgsUseCase(orgRepository);
  final getCurrentUserUseCase = GetCurrentUserUseCase(authRepository);
  final updateOrganizationUseCase = UpdateOrganizationUseCase(orgRepository);
  final checkLoginUseCase = CheckLogInUsecase(authRepository);
  final createWorkspaceUseCase = CreateWorkspaceUsecase(workspaceRepository);
  final logoutUseCase = AuthLogoutUseCase(authRepository);
  final getWorkspacesUseCase = GetWorkspaceUseCase(workspaceRepository);
  final leaveFromWorkspaceUseCase = LeaveWorkspaceUseCase(workspaceRepository);
  final getRepositoriesUseCase = GetRepositoriesUseCase(workspaceRepository);
  final searchUserUseCase = SearchUsersUseCase(membershipRepository);
  final inviteMemberToWorkspaceUseCase = InviteMemberToWorkspaceUseCase(
    membershipRepository,
  );
  final addRepoCollaboratorUseCase = AddRepoCollaboratorUseCase(
    membershipRepository,
  );
  final removeTeamMemberUseCase = RemoveTeamMemberUseCase(membershipRepository);
  final updateTeamMemberRoleUseCase = UpdateTeamMemberRoleUseCase(
    membershipRepository,
  );
  final ensureLocalTeamMemberUseCase = EnsureLocalTeamMemberUseCase(
    membershipRepository,
  );
  final getTeamMembersUseCase = GetTeamMembersUseCase(membershipRepository);
  final editUserDetailsUseCase = EditUserDetailsUsecase(profileRepository);
  final getOrgMembersUseCase = GetOrgMembersUseCase(profileRepository);
  final inviteMemberToOrganizationUseCase = InviteMemberToOrganizationUseCase(
    profileRepository,
  );
  final updatePersonalInfoUseCase = UpdatePersonalInfoUsecase(
    profileRepository,
  );
  final removeOrgMemberUseCase = RemoveOrgMemberUseCase(profileRepository);
  final deleteWorkspaceUseCase = DeleteWorkspaceUseCase(workspaceRepository);
  final updateWorkspaceUseCase = UpdateWorkspaceUseCase(workspaceRepository);
  final createTeamUseCase = CreateTeamUseCase(teamsRepository);
  final deleteTeamUseCase = DeleteTeamUseCase(teamsRepository);
  final updateTeamUseCase = UpdateTeamUseCase(teamsRepository);
  final getTeamsUseCase = GetTeamsUseCase(teamsRepository);
  final getWorkspaceMembersUseCase = GetWorkspaceMembersUseCase(
    membershipRepository,
  );
  final selectPictureUseCase = SelectProfilePictureUseCase(sharedRepository);

  final announcementDatasource = WorkspaceAnnouncementDatasourceImpl(
    firestore: firestoreInstance,
  );
  final announcementRepository = WorkspaceAnnouncementRepositoryImpl(
    announcementDatasource,
  );
  final watchWorkspaceAnnouncementsUseCase = WatchWorkspaceAnnouncementsUseCase(
    announcementRepository,
  );
  final createWorkspaceAnnouncementUseCase = CreateWorkspaceAnnouncementUseCase(
    announcementRepository,
  );

  final stakeholderDatasource = StakeholderDatasourceImpl(
    firestore: firestoreInstance,
  );
  final stakeholderRepository = StakeholderRepositoryImpl(
    stakeholderDatasource,
  );
  final watchStakeholdersUseCase = WatchStakeholdersUseCase(
    stakeholderRepository,
  );
  final inviteStakeholdersUseCase = InviteStakeholdersUseCase(
    stakeholderRepository,
  );
  final reinviteStakeholderUseCase = ReinviteStakeholderUseCase(
    stakeholderRepository,
  );
  final stakeholderInviteDeliveryDatasource =
      StakeholderInviteDeliveryDatasourceImpl(firestore: firestoreInstance);
  final stakeholderProfileLookup = StakeholderProfileCallableDatasource();

  final gitHubAppFirestoreDatasource = GitHubAppFirestoreDatasourceImpl(
    firestore: firestoreInstance,
  );
  final gitHubAppRemoteDatasource = GitHubAppRemoteDatasourceImpl();
  final gitHubAppRepository = GitHubAppRepositoryImpl(
    firestore: gitHubAppFirestoreDatasource,
    remote: gitHubAppRemoteDatasource,
  );
  final watchGitHubAppInstallationUseCase = WatchGitHubAppInstallationUseCase(
    gitHubAppRepository,
  );
  final prepareGitHubAppInstallUseCase = PrepareGitHubAppInstallUseCase(
    gitHubAppRepository,
  );
  final refreshGitHubAppInstallationUseCase =
      RefreshGitHubAppInstallationUseCase(gitHubAppRepository);
  final syncTeamGitHubUseCase = SyncTeamGitHubUseCase(gitHubAppRepository);

  runApp(
    ProviderScope(
      overrides: [
        rootNavigatorKeyProvider.overrideWithValue(rootNavigatorKey),
        createIssueUseCaseProvider.overrideWithValue(createIssueUseCase),
        updateIssueUseCaseProvider.overrideWithValue(updateIssueUseCase),
        transitionTaskStatusUseCaseProvider.overrideWithValue(
          transitionTaskStatusUseCase,
        ),
        deleteIssueUseCaseProvider.overrideWithValue(deleteIssueUseCase),
        getIssueUseCaseProvider.overrideWithValue(getIssueUseCase),
        getAllIssuesUseCaseProvider.overrideWithValue(getAllIssuesUseCase),
        getAssignedIssuesUseCaseProvider.overrideWithValue(
          getAssignedIssuesUseCase,
        ),
        taskActivityDatasourceProvider.overrideWithValue(
          taskActivityDatasource,
        ),
        issueRemoteDatasourceProvider.overrideWithValue(issueRemoteDatasource),
        createMilestoneUseCaseProvider.overrideWithValue(
          createMilestoneUseCase,
        ),
        updateMilestoneUseCaseProvider.overrideWithValue(
          updateMilestoneUseCase,
        ),
        deleteMilestoneUseCaseProvider.overrideWithValue(
          deleteMilestoneUseCase,
        ),
        getMilestonesUseCaseProvider.overrideWithValue(getMilestonesUseCase),
        adjustMilestoneCountsUseCaseProvider.overrideWithValue(
          adjustMilestoneCountsUseCase,
        ),
        getRepoPermissionUseCaseProvider.overrideWithValue(
          getRepoPermissionUseCase,
        ),
        getTeamsUseCaseProvider.overrideWithValue(getTeamsUseCase),
        getWorkspaceMembersUseCaseProvider.overrideWithValue(
          getWorkspaceMembersUseCase,
        ),
        watchWorkspaceAnnouncementsUseCaseProvider.overrideWithValue(
          watchWorkspaceAnnouncementsUseCase,
        ),
        watchMessagesUseCaseProvider.overrideWithValue(watchMessagesUseCase),
        sendTextMessageUseCaseProvider.overrideWithValue(sendTextMessageUseCase),
        sendMediaMessageUseCaseProvider.overrideWithValue(
          sendMediaMessageUseCase,
        ),
        updateWorkspaceUseCaseProvider.overrideWithValue(
          updateWorkspaceUseCase,
        ),
        createWorkspaceAnnouncementUseCaseProvider.overrideWithValue(
          createWorkspaceAnnouncementUseCase,
        ),
        watchStakeholdersUseCaseProvider.overrideWithValue(
          watchStakeholdersUseCase,
        ),
        inviteStakeholdersUseCaseProvider.overrideWithValue(
          inviteStakeholdersUseCase,
        ),
        reinviteStakeholderUseCaseProvider.overrideWithValue(
          reinviteStakeholderUseCase,
        ),
        stakeholderInviteDeliveryDatasourceProvider.overrideWithValue(
          stakeholderInviteDeliveryDatasource,
        ),
        stakeholderProfileLookupProvider.overrideWithValue(
          stakeholderProfileLookup,
        ),
        watchGitHubAppInstallationUseCaseProvider.overrideWithValue(
          watchGitHubAppInstallationUseCase,
        ),
        prepareGitHubAppInstallUseCaseProvider.overrideWithValue(
          prepareGitHubAppInstallUseCase,
        ),
        refreshGitHubAppInstallationUseCaseProvider.overrideWithValue(
          refreshGitHubAppInstallationUseCase,
        ),
        syncTeamGitHubUseCaseProvider.overrideWithValue(syncTeamGitHubUseCase),
      ],
      child: RepositoryProvider.value(
        value: selectPictureUseCase,
        child: MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) => WorkspaceActionBloc(
                createWorkspaceUseCase: createWorkspaceUseCase,
                deleteWorkspaceUseCase: deleteWorkspaceUseCase,
                editWorkspaceUseCase: updateWorkspaceUseCase,
                leaveWorkspaceUseCase: leaveFromWorkspaceUseCase,
              ),
            ),
            BlocProvider(
              create: (_) => AuthBloc(
                authUseCase,
                fetchUserOrgsUseCase,
                getCurrentUserUseCase,
                updateOrganizationUseCase,
                checkLoginUseCase,
                logoutUseCase,
              ),
            ),
            BlocProvider(
              create: (_) =>
                  WorkspaceBloc(getWorkspaceUseCase: getWorkspacesUseCase),
            ),
            BlocProvider(
              create: (_) => RepositoryBloc(
                getRepositoriesUseCase: getRepositoriesUseCase,
              ),
            ),
            BlocProvider(
              create: (_) => MembershipBloc(
                inviteMemberToWorkspaceUseCase: inviteMemberToWorkspaceUseCase,
                addRepoCollaboratorUseCase: addRepoCollaboratorUseCase,
                removeTeamMemberUseCase: removeTeamMemberUseCase,
                updateTeamMemberRoleUseCase: updateTeamMemberRoleUseCase,
                ensureLocalTeamMemberUseCase: ensureLocalTeamMemberUseCase,
              ),
            ),
            BlocProvider(
              create: (_) => WatchTeamMembersBloc(getTeamMembersUseCase),
            ),
            BlocProvider(
              create: (_) => ProfileBloc(
                editUserDetailsUsecase: editUserDetailsUseCase,
                getOrgMembersUseCase: getOrgMembersUseCase,
                searchUsersUseCase: searchUserUseCase,
                inviteMemberToOrganizationUseCase:
                    inviteMemberToOrganizationUseCase,
                updatePersonalInfoUsecase: updatePersonalInfoUseCase,
                removeOrgMemberUseCase: removeOrgMemberUseCase,
              ),
            ),
            BlocProvider(
              create: (_) => TeamsBloc(
                createTeamUseCase: createTeamUseCase,
                deleteTeamUseCase: deleteTeamUseCase,
                updateTeamUseCase: updateTeamUseCase,
              ),
            ),
            BlocProvider(create: (_) => WatchTeamBloc(getTeamsUseCase)),
            BlocProvider(
              create: (_) => WatchMembersBloc(getWorkspaceMembersUseCase),
            ),
            BlocProvider(
              create: (_) => WatchMilestonesBloc(watchMilestonesUseCase),
            ),
            BlocProvider(
              create: (_) => ChatBloc(
                watchMessagesUseCase: watchMessagesUseCase,
                sendTextMessageUseCase: sendTextMessageUseCase,
                sendMediaMessageUseCase: sendMediaMessageUseCase,
              ),
            ),
            BlocProvider(
              create: (_) => MediaBloc(
                pickImageUseCase: pickImageUseCase,
                pickDocumentUseCase: pickDocumentUseCase,
                startVoiceRecordingUseCase: startVoiceRecordingUseCase,
                stopVoiceRecordingUseCase: stopVoiceRecordingUseCase,
                cancelVoiceRecordingUseCase: cancelVoiceRecordingUseCase,
                uploadMediaUseCase: uploadMediaUseCase,
                openDocumentUseCase: openDocumentUseCase,
              ),
            ),
          ],
          child: const AppRouterHost(),
        ),
      ),
    ),
  );
}

import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/constants/repo_roles.dart';
import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/chat/chat/chat_app_bar.dart';
import 'package:dev_hub/features/chat/chat/chat_input_bar.dart';
import 'package:dev_hub/features/chat/chat/chat_pull_request_card.dart';
import 'package:dev_hub/features/chat/chat/chat_task_created_card.dart';
import 'package:dev_hub/features/chat/chat/chat_text_message_bubble.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:dev_hub/features/chat/presentation/mappers/message_ui_mapper.dart';
import 'package:dev_hub/features/media/domain/entity/media_attachment_entity.dart';
import 'package:dev_hub/features/media/presentation/bloc/media_bloc.dart';
import 'package:dev_hub/features/media/presentation/widgets/image_source_sheet.dart';
import 'package:dev_hub/features/media/presentation/widgets/media_message_bubble.dart';
import 'package:dev_hub/features/media/presentation/widgets/media_upload_banner.dart';
import 'package:dev_hub/features/media/presentation/widgets/voice_recording_bar.dart';
import 'package:dev_hub/features/membership/bloc/membership_bloc.dart';
import 'package:dev_hub/features/membership/bloc/watch_team_members_bloc/watch_team_members_bloc.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/calls/presentation/services/team_call_starter.dart';
import 'package:dev_hub/features/calls/presentation/widgets/call_history_sheet.dart';
import 'package:dev_hub/features/calls/presentation/widgets/team_call_recipient_picker_sheet.dart';
import 'package:dev_hub/features/notifications/presentation/providers/notification_providers.dart';
import 'package:dev_hub/features/task_management/presentation/create_task_bottom_sheet.dart';
import 'package:dev_hub/features/task_management/providers/tasks_provider.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Team chat room — Firestore-backed realtime text messages.
class TeamChatScreen extends ConsumerStatefulWidget {
  final TeamEntity team;

  /// Prefer passing this from workspace detail so RBAC does not depend on
  /// [WorkspaceBloc] (invited users may not have the workspace in that list).
  final WorkspaceEntity? workspace;

  const TeamChatScreen({super.key, required this.team, this.workspace});

  @override
  ConsumerState<TeamChatScreen> createState() => _TeamChatScreenState();
}

class _TeamChatScreenState extends ConsumerState<TeamChatScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _ensureSelfRequested = false;
  int _lastMessageCount = 0;
  bool _chatMuted = false;
  bool _searchOpen = false;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  String? _handledIncomingCallId;
  late final MediaBloc _mediaBloc;

  @override
  void initState() {
    super.initState();
    _mediaBloc = context.read<MediaBloc>();
    context.read<WatchTeamMembersBloc>().add(
      WatchTeamMembersStarted(
        workspaceId: widget.team.workspaceId,
        teamId: widget.team.id.toString(),
      ),
    );
    context.read<ChatBloc>().add(
      ChatWatchStarted(
        workspaceId: widget.team.workspaceId,
        teamId: widget.team.id.toString(),
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadTeamTasks();
      _loadChatMutePreference();
    });
  }

  Future<void> _loadChatMutePreference() async {
    final auth = context.read<AuthBloc>().state;
    if (auth is! AuthenticatedState) return;
    final repo = ref.read(notificationPreferencesRepositoryProvider);
    final prefs = await repo.load(auth.user.id);
    if (!mounted) return;
    setState(() {
      _chatMuted = prefs.isTeamChatMuted(
        workspaceId: widget.team.workspaceId,
        teamId: widget.team.id.toString(),
      );
    });
  }

  Future<void> _toggleChatMute() async {
    final auth = context.read<AuthBloc>().state;
    if (auth is! AuthenticatedState) return;
    final nextMuted = !_chatMuted;
    final repo = ref.read(notificationPreferencesRepositoryProvider);
    await repo.setTeamChatMuted(
      userId: auth.user.id,
      workspaceId: widget.team.workspaceId,
      teamId: widget.team.id.toString(),
      muted: nextMuted,
    );
    if (!mounted) return;
    setState(() => _chatMuted = nextMuted);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          nextMuted
              ? 'Chat notifications muted for this team'
              : 'Chat notifications unmuted for this team',
        ),
      ),
    );
  }

  void _ensureSelfInTeam(List<MemberEntity> members) {
    if (_ensureSelfRequested) return;
    final auth = context.read<AuthBloc>().state;
    if (auth is! AuthenticatedState) return;
    final user = auth.user;
    if (user.githubUsername.isEmpty) return;
    final already = members.any(
      (m) =>
          m.githubUsername.toLowerCase() == user.githubUsername.toLowerCase(),
    );
    if (already) return;
    _ensureSelfRequested = true;
    context.read<MembershipBloc>().add(
      EnsureSelfOnTeamEvent(
        workspaceId: widget.team.workspaceId,
        teamId: widget.team.id.toString(),
        memberUid: '${user.githubId}',
        username: user.githubUsername,
        displayName: user.displayName,
        avatarUrl: user.avatarUrl ?? '',
        email: user.email,
        role: RepoRoles.teamLead.label,
        isTeamLead: true,
      ),
    );
  }

  @override
  void dispose() {
    _mediaBloc.add(const MediaRecordingCancelled());
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  String get _tasksKey => teamTasksKey(
    workspaceId: widget.team.workspaceId,
    teamId: widget.team.id.toString(),
  );

  String get _owner => widget.team.resolvedOwner;

  String get _repo => widget.team.resolvedRepo;

  void _loadTeamTasks() {
    ref
        .read(tasksProvider(_tasksKey).notifier)
        .loadTasks(owner: _owner, repo: _repo);
  }

  void _scrollToBottom({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final offset = _scrollController.position.maxScrollExtent;
      if (animate) {
        _scrollController.animateTo(
          offset,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      } else {
        _scrollController.jumpTo(offset);
      }
    });
  }

  void _handleSendMessage(String text) {
    final auth = context.read<AuthBloc>().state;
    if (auth is! AuthenticatedState) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Sign in to send messages')));
      return;
    }
    final user = auth.user;
    final displayName = user.displayName.isNotEmpty
        ? user.displayName
        : user.githubUsername;

    context.read<ChatBloc>().add(
      ChatSendTextRequested(
        workspaceId: widget.team.workspaceId,
        teamId: widget.team.id.toString(),
        senderId: user.id,
        senderName: displayName,
        senderAvatarUrl: user.avatarUrl,
        text: text,
      ),
    );
  }

  bool _ensureSignedIn() {
    if (_authUser() != null) return true;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Sign in to send messages')));
    return false;
  }

  Future<void> _pickImage() async {
    if (!_ensureSignedIn()) return;
    final source = await ImageSourceSheet.show(context);
    if (source == null || !mounted) return;
    _mediaBloc.add(
      MediaImagePickRequested(
        source: source,
        workspaceId: widget.team.workspaceId,
        teamId: widget.team.id.toString(),
        userId: _currentUserId(),
      ),
    );
  }

  void _pickDocument() {
    if (!_ensureSignedIn()) return;
    _mediaBloc.add(
      MediaDocumentPickRequested(
        workspaceId: widget.team.workspaceId,
        teamId: widget.team.id.toString(),
        userId: _currentUserId(),
      ),
    );
  }

  void _startRecording() {
    if (!_ensureSignedIn()) return;
    _mediaBloc.add(const MediaRecordingStarted());
  }

  void _sendRecording() {
    _mediaBloc.add(
      MediaRecordingFinished(
        workspaceId: widget.team.workspaceId,
        teamId: widget.team.id.toString(),
        userId: _currentUserId(),
      ),
    );
  }

  void _handleMediaState(BuildContext context, MediaState state) {
    if (state is MediaFailure) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(state.message)));
    } else if (state is MediaUploaded &&
        state.workspaceId == widget.team.workspaceId &&
        state.teamId == widget.team.id.toString()) {
      _sendMediaMessage(state.attachment);
    }
  }

  void _sendMediaMessage(MediaAttachmentEntity attachment) {
    final user = _authUser();
    if (user == null) return;
    final displayName = user.displayName.isNotEmpty
        ? user.displayName
        : user.githubUsername;

    context.read<ChatBloc>().add(
      ChatSendMediaRequested(
        workspaceId: widget.team.workspaceId,
        teamId: widget.team.id.toString(),
        senderId: user.id,
        senderName: displayName,
        senderAvatarUrl: user.avatarUrl,
        type: attachment.kind.wireName,
        mediaUrl: attachment.url,
        fileName: attachment.fileName,
        fileSizeBytes: attachment.sizeBytes,
        mimeType: attachment.mimeType,
        durationMs: attachment.durationMs,
      ),
    );
  }

  WorkspaceEntity? _resolveWorkspace() {
    if (widget.workspace != null) return widget.workspace;
    final state = context.read<WorkspaceBloc>().state;
    if (state is! WorkspaceDisplayState) return null;
    try {
      return state.workspaces.firstWhere(
        (w) => w.id == widget.team.workspaceId,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _openTeamInfo() async {
    final workspace = _resolveWorkspace();
    if (workspace == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Workspace not found for this team')),
      );
      return;
    }
    final result = await context.openTeamInfo(
      team: widget.team,
      workspace: workspace,
    );
    if (result == 'search' && mounted) {
      _openChatSearch();
    }
  }

  void _openChatSearch() {
    setState(() => _searchOpen = true);
  }

  void _closeChatSearch() {
    _searchController.clear();
    setState(() {
      _searchOpen = false;
      _searchQuery = '';
    });
  }

  bool _messageMatchesSearch(ChatMessage message) {
    if (_searchQuery.isEmpty) return true;
    final haystack = [
      message.text,
      message.senderName,
      message.prTitle,
      message.prTask,
      message.fileName,
    ].whereType<String>().join(' ').toLowerCase();
    return haystack.contains(_searchQuery);
  }

  void _openCreateTaskSheet() {
    CustomBottomSheet.show(
      context: context,
      child: CreateTaskBottomSheet(team: widget.team),
    );
  }

  void _openTasksScreen({bool board = false}) {
    final user = _authUser();
    if (user == null) return;
    context.openTeamTasks(
      team: widget.team,
      workspace: _resolveWorkspace(),
      githubUsername: user.githubUsername,
      initialBoardView: board,
    );
  }

  Future<void> _openTaskFromChat(ChatMessage message) async {
    final taskId = message.taskId;
    final user = _authUser();
    if (taskId == null || taskId.isEmpty || user == null) return;

    final key = teamTasksKey(
      workspaceId: widget.team.workspaceId,
      teamId: widget.team.id.toString(),
    );
    final notifier = ref.read(tasksProvider(key).notifier);
    final match = await notifier.fetchTaskById(
      issueId: taskId,
      owner: _owner,
      repo: _repo,
    );
    if (match == null || !mounted) return;
    context.openTaskDetail(
      team: widget.team,
      task: match,
      githubUsername: user.githubUsername,
    );
  }

  Future<void> _openExternalUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// Prefer live Members stream; fall back to denormalized [TeamEntity.memberCount].
  int _displayMemberCount(WatchTeamMembersState membersState) {
    if (membersState is WatchTeamMembersLoaded &&
        membersState.members.isNotEmpty) {
      return membersState.members.length;
    }
    return widget.team.memberCount;
  }

  String _currentUserId() {
    final auth = context.read<AuthBloc>().state;
    if (auth is AuthenticatedState) return auth.user.id;
    return '';
  }

  UserEntity? _authUser() {
    final auth = context.read<AuthBloc>().state;
    if (auth is AuthenticatedState) return auth.user;
    return null;
  }

  Future<void> _startCall(
    CallMediaType mediaType,
    List<MemberEntity> members,
  ) async {
    final user = _authUser();
    if (user == null) return;
    final workspace = _resolveWorkspace();
    final canCall = AccessControl.canInitiateTeamCall(
      workspace: workspace,
      team: widget.team,
      githubId: '${user.githubId}',
      githubUsername: user.githubUsername,
      members: members,
    );
    if (!canCall) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Only workspace admins and team leads can start calls.',
          ),
        ),
      );
      return;
    }

    final teamName = widget.team.name.isNotEmpty ? widget.team.name : 'Team';
    final selection = await TeamCallRecipientPickerSheet.show(
      context,
      members: members,
      currentGithubUsername: user.githubUsername,
      mediaType: mediaType,
      teamName: teamName,
    );
    if (selection == null || !mounted) return;
    await TeamCallStarter.startTeamCall(
      context: context,
      ref: ref,
      workspaceId: widget.team.workspaceId,
      teamId: widget.team.id.toString(),
      teamDisplayName: teamName,
      callerFirebaseUid: user.id,
      members: members,
      mediaType: mediaType,
      selection: selection,
    );
  }

  void _openCallHistory(String? firebaseUid) {
    if (firebaseUid == null || firebaseUid.isEmpty) return;
    CallHistorySheet.show(
      context,
      workspaceId: widget.team.workspaceId,
      teamId: widget.team.id.toString(),
      participantUid: firebaseUid,
    );
  }

  bool _canCreateTask({
    required WorkspaceEntity? workspace,
    required List<MemberEntity> members,
  }) {
    final user = _authUser();
    if (user == null) return false;
    return AccessControl.canManageTeam(
      workspace: workspace,
      team: widget.team,
      githubId: '${user.githubId}',
      githubUsername: user.githubUsername,
      members: members,
    );
  }

  @override
  Widget build(BuildContext context) {
    final teamName = widget.team.name.isNotEmpty
        ? widget.team.name
        : 'Frontend Team';
    final user = _authUser();

    // Must run in ConsumerState.build — not inside nested BlocBuilder builders.
    if (user != null) {
      ref.listen(
        incomingTeamCallsProvider(
          IncomingCallKey(
            workspaceId: widget.team.workspaceId,
            teamId: widget.team.id.toString(),
            calleeUid: user.id,
          ),
        ),
        (prev, next) {
          final ringing = next.asData?.value ?? const [];
          if (ringing.isEmpty) return;
          final call = ringing.first;
          if (_handledIncomingCallId == call.id) return;
          _handledIncomingCallId = call.id;
          TeamCallStarter.openIncoming(
            context: context,
            call: call,
            localFirebaseUid: user.id,
          );
        },
      );
    }

    return BlocListener<WatchTeamMembersBloc, WatchTeamMembersState>(
      listener: (context, state) {
        if (state is WatchTeamMembersLoaded) {
          _ensureSelfInTeam(state.members);
        }
      },
      child: BlocListener<ChatBloc, ChatState>(
        listener: (context, chatState) {
          if (chatState is ChatLoaded) {
            if (chatState.sendError != null &&
                chatState.sendError!.isNotEmpty) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(chatState.sendError!)));
            }
            if (chatState.messages.length != _lastMessageCount) {
              _lastMessageCount = chatState.messages.length;
              _scrollToBottom(animate: _lastMessageCount > 0);
            }
          }
        },
        child: BlocBuilder<WatchTeamMembersBloc, WatchTeamMembersState>(
          builder: (context, membersState) {
            final memberCount = _displayMemberCount(membersState);
            final members = membersState is WatchTeamMembersLoaded
                ? membersState.members
                : <MemberEntity>[];
            final workspace = _resolveWorkspace();
            final canCreateTask = _canCreateTask(
              workspace: workspace,
              members: members,
            );
            final canInitiateCall =
                user != null &&
                AccessControl.canInitiateTeamCall(
                  workspace: workspace,
                  team: widget.team,
                  githubId: '${user.githubId}',
                  githubUsername: user.githubUsername,
                  members: members,
                );

            return Scaffold(
              backgroundColor: AppColors.surfaceContainerLow,
              appBar: ChatAppBar(
                team: widget.team,
                teamTitle: teamName,
                memberCount: memberCount,
                onTasksTap: () => _openTasksScreen(),
                onKanbanTap: () => _openTasksScreen(board: true),
                onInfoTap: _openTeamInfo,
                chatNotificationsMuted: _chatMuted,
                onToggleChatMute: _toggleChatMute,
                onCallTap: canInitiateCall
                    ? () => _startCall(CallMediaType.voice, members)
                    : null,
                onVideoTap: canInitiateCall
                    ? () => _startCall(CallMediaType.video, members)
                    : null,
                onCallHistoryTap: user == null
                    ? null
                    : () => _openCallHistory(user.id),
                onSearchTap: _openChatSearch,
              ),
              body: Column(
                children: [
                  if (_searchOpen)
                    Material(
                      color: AppColors.cardOf(context),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                autofocus: true,
                                decoration: const InputDecoration(
                                  hintText: 'Search messages',
                                  prefixIcon: Icon(Icons.search),
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                ),
                                onChanged: (value) {
                                  setState(() {
                                    _searchQuery = value.trim().toLowerCase();
                                  });
                                },
                              ),
                            ),
                            IconButton(
                              tooltip: 'Close search',
                              onPressed: _closeChatSearch,
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Expanded(
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppColors.surfaceContainerLow,
                            AppColors.background,
                          ],
                        ),
                      ),
                      child: BlocBuilder<ChatBloc, ChatState>(
                        builder: (context, chatState) {
                          if (chatState is ChatLoading ||
                              chatState is ChatInitial) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          if (chatState is ChatFailure) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      chatState.message,
                                      textAlign: TextAlign.center,
                                      style: AppTextStyles.body.copyWith(
                                        color: AppColors.error,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    FilledButton(
                                      onPressed: () {
                                        context.read<ChatBloc>().add(
                                          ChatWatchStarted(
                                            workspaceId:
                                                widget.team.workspaceId,
                                            teamId: widget.team.id.toString(),
                                          ),
                                        );
                                      },
                                      style: FilledButton.styleFrom(
                                        backgroundColor:
                                            AppColors.primaryContainer,
                                      ),
                                      child: const Text(
                                        'Retry',
                                        style: TextStyle(
                                          color: AppColors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }

                          final loaded = chatState as ChatLoaded;
                          final currentUserId = _currentUserId();
                          final uiMessages = loaded.messages
                              .map(
                                (m) => m.toChatMessage(
                                  currentUserId: currentUserId,
                                ),
                              )
                              .where(_messageMatchesSearch)
                              .toList();

                          if (uiMessages.isEmpty) {
                            return Center(
                              child: Text(
                                _searchQuery.isEmpty
                                    ? 'No messages yet.\nSay hello to the team.'
                                    : 'No messages match that search.',
                                textAlign: TextAlign.center,
                                style: AppTextStyles.body.copyWith(
                                  color: AppColors.mutedOf(context),
                                ),
                              ),
                            );
                          }

                          return ListView.builder(
                            controller: _scrollController,
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.md,
                              AppSpacing.sm,
                              AppSpacing.md,
                              AppSpacing.md,
                            ),
                            itemCount: uiMessages.length,
                            itemBuilder: (context, index) {
                              final message = uiMessages[index];
                              if (message.type == ChatMessageType.image ||
                                  message.type == ChatMessageType.file ||
                                  message.type == ChatMessageType.audio) {
                                return MediaMessageBubble(message: message);
                              }
                              if (message.type == ChatMessageType.taskCreated) {
                                return ChatTaskCreatedCard(
                                  message: message,
                                  onTap: () => _openTaskFromChat(message),
                                );
                              }
                              if (message.type == ChatMessageType.pullRequest) {
                                return ChatPullRequestCard(
                                  message: message,
                                  onOpenTask: message.taskId != null
                                      ? () => _openTaskFromChat(message)
                                      : null,
                                  onViewGitHub: message.prUrl != null
                                      ? () => _openExternalUrl(message.prUrl!)
                                      : null,
                                );
                              }
                              return ChatTextMessageBubble(message: message);
                            },
                          );
                        },
                      ),
                    ),
                  ),
                  BlocConsumer<MediaBloc, MediaState>(
                    listener: _handleMediaState,
                    builder: (context, mediaState) {
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (mediaState is MediaUploading)
                            MediaUploadBanner(kind: mediaState.kind),
                          ChatInputBar(
                            teamName: teamName,
                            onSendMessage: _handleSendMessage,
                            onCreateTask: canCreateTask
                                ? _openCreateTaskSheet
                                : null,
                            onPickMedia: _pickImage,
                            onPickDocument: _pickDocument,
                            onVoiceRecord: _startRecording,
                            recordingBar: mediaState is MediaRecording
                                ? VoiceRecordingBar(
                                    startedAt: mediaState.startedAt,
                                    onCancel: () => _mediaBloc.add(
                                      const MediaRecordingCancelled(),
                                    ),
                                    onSend: _sendRecording,
                                  )
                                : null,
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

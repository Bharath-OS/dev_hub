import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/constants/repo_roles.dart';
import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/core/utils/safe_launch_url.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/chat/chat/chat_app_bar.dart';
import 'package:dev_hub/features/chat/chat/chat_input_bar.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/chat/data/team_chat_read_datasource.dart';
import 'package:dev_hub/features/chat/domain/chat_unread.dart';
import 'package:dev_hub/features/chat/domain/entity/message_entity.dart';
import 'package:dev_hub/features/chat/domain/task_chat_visibility.dart';
import 'package:dev_hub/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:dev_hub/features/chat/presentation/mappers/message_ui_mapper.dart';
import 'package:dev_hub/features/chat/presentation/widgets/chat_message_list.dart';
import 'package:dev_hub/features/chat/presentation/widgets/chat_send_failure_banner.dart';
import 'package:dev_hub/features/media/domain/entity/media_attachment_entity.dart';
import 'package:dev_hub/features/media/presentation/bloc/media_bloc.dart';
import 'package:dev_hub/features/media/presentation/widgets/image_source_sheet.dart';
import 'package:dev_hub/features/media/presentation/widgets/media_upload_banner.dart';
import 'package:dev_hub/features/media/presentation/widgets/voice_recording_bar.dart';
import 'package:dev_hub/features/membership/bloc/membership_bloc.dart';
import 'package:dev_hub/features/membership/bloc/watch_team_members_bloc/watch_team_members_bloc.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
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
  bool _readStateLoaded = false;
  bool _landed = false;
  String _lastReadMessageId = '';
  String _landingMentionId = '';
  String? _readUid;
  TeamChatReadDatasource? _readDatasource;
  Set<String> _visitedMentionIds = {};
  List<MessageEntity> _visibleMessages = const [];
  final Map<String, GlobalKey> _messageKeys = {};
  bool _searchOpen = false;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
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
    _scrollController.addListener(_onChatScrolled);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadTeamTasks();
      _loadChatMutePreference();
      _loadReadState();
    });
  }

  Future<void> _loadReadState() async {
    final user = _authUser();
    if (user == null) {
      if (mounted) setState(() => _readStateLoaded = true);
      return;
    }
    _readUid = user.id;
    _readDatasource = ref.read(teamChatReadDatasourceProvider);
    try {
      final state = await _readDatasource!.load(
        uid: user.id,
        workspaceId: widget.team.workspaceId,
        teamId: widget.team.id.toString(),
      );
      if (!mounted) return;
      setState(() {
        _lastReadMessageId = state.lastReadMessageId;
        _visitedMentionIds = {...state.visitedMentionIds};
        _readStateLoaded = true;
      });
    } catch (_) {
      if (mounted) setState(() => _readStateLoaded = true);
    }
  }

  GlobalKey _keyFor(String messageId) {
    return _messageKeys.putIfAbsent(messageId, GlobalKey.new);
  }

  List<String> _pendingMentionIds() {
    final user = _authUser();
    if (user == null) return const [];
    return ChatUnread.pendingMentionIds(
      messages: [
        for (final message in _visibleMessages)
          ChatMentionCandidate(
            id: message.id,
            senderId: message.senderId,
            text: message.text,
            mentionedUsernames: message.mentionedUsernames,
          ),
      ],
      username: user.githubUsername,
      visitedIds: _visitedMentionIds,
      currentUserId: user.id,
    );
  }

  void _onChatScrolled() {
    if (!_landed || _visibleMessages.isEmpty) return;
    final reached = _lastVisibleMessageId();
    if (reached == null || reached == _lastReadMessageId) return;
    final ids = [for (final message in _visibleMessages) message.id];
    final previous = ids.indexOf(_lastReadMessageId);
    final next = ids.indexOf(reached);
    if (next < 0) return;
    if (previous >= 0 && next < previous) return;
    _lastReadMessageId = reached;
    if (_landingMentionId.isNotEmpty &&
        ChatUnread.landingMentionPassed(
          messageIds: ids,
          landingMentionId: _landingMentionId,
          lastReadMessageId: _lastReadMessageId,
        )) {
      _visitedMentionIds.add(_landingMentionId);
      _landingMentionId = '';
    }
    _persistReadState();
    if (mounted) setState(() {});
  }

  String? _lastVisibleMessageId() {
    String? last;
    final screenHeight = MediaQuery.sizeOf(context).height;
    for (final message in _visibleMessages) {
      final box =
          _messageKeys[message.id]?.currentContext?.findRenderObject()
              as RenderBox?;
      if (box == null || !box.hasSize) continue;
      final top = box.localToGlobal(Offset.zero).dy;
      if (top < screenHeight && top + box.size.height > 0) {
        last = message.id;
      }
    }
    return last;
  }

  Future<void> _persistReadState() async {
    final uid = _readUid;
    final datasource = _readDatasource;
    if (uid == null || datasource == null || _lastReadMessageId.isEmpty) return;
    try {
      await datasource.save(
        uid: uid,
        workspaceId: widget.team.workspaceId,
        teamId: widget.team.id.toString(),
        lastReadMessageId: _lastReadMessageId,
        visitedMentionIds: _visitedMentionIds,
      );
    } catch (_) {}
  }

  Future<void> _landOnMessages(List<MessageEntity> messages) async {
    if (_landed || !_readStateLoaded || messages.isEmpty) return;
    _landed = true;
    final ids = [for (final message in messages) message.id];
    final unread = ChatUnread.firstUnreadIndex(
      messageIds: ids,
      lastReadMessageId: _lastReadMessageId,
    );
    if (unread == null) {
      _lastReadMessageId = ids.last;
      _scrollToBottom(animate: false);
      await _persistReadState();
      return;
    }
    final target = messages[unread];
    final user = _authUser();
    if (user != null &&
        ChatMentionCandidate(
          id: target.id,
          senderId: target.senderId,
          text: target.text,
          mentionedUsernames: target.mentionedUsernames,
        ).mentions(user.githubUsername) &&
        target.senderId != user.id) {
      _landingMentionId = target.id;
    }
    await _jumpToMessage(target.id, messages);
  }

  Future<void> _jumpToMessage(
    String messageId,
    List<MessageEntity> messages,
  ) async {
    for (var attempt = 0; attempt < 8; attempt++) {
      final targetContext = _messageKeys[messageId]?.currentContext;
      if (targetContext != null && targetContext.mounted) {
        await Scrollable.ensureVisible(
          targetContext,
          alignment: 0.12,
          duration: const Duration(milliseconds: 220),
        );
        return;
      }
      final index = messages.indexWhere((message) => message.id == messageId);
      if (index < 0 || !_scrollController.hasClients) return;
      final max = _scrollController.position.maxScrollExtent;
      final target = messages.length <= 1
          ? 0.0
          : max * (index / (messages.length - 1));
      _scrollController.jumpTo(target.clamp(0.0, max));
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
    }
  }

  Future<void> _jumpToNextMention() async {
    final pending = _pendingMentionIds();
    if (pending.isEmpty) return;
    final target = pending.first;
    _visitedMentionIds.add(target);
    if (_landingMentionId == target) _landingMentionId = '';
    setState(() {});
    await _jumpToMessage(target, _visibleMessages);
    await _persistReadState();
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
    try {
      await repo.setTeamChatMuted(
        userId: auth.user.id,
        workspaceId: widget.team.workspaceId,
        teamId: widget.team.id.toString(),
        muted: nextMuted,
      );
      if (!mounted) return;
      setState(() => _chatMuted = nextMuted);
      showAppSuccess(
        context,
        nextMuted
            ? 'Chat notifications muted for this team'
            : 'Chat notifications unmuted for this team',
      );
    } catch (e) {
      if (mounted) {
        showAppError(context, e, message: 'Could not update chat mute');
      }
    }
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
    // This backfill grants Team Lead, so only run it for people who already
    // manage the team.
    final workspace = _resolveWorkspace();
    final githubId = '${user.githubId}';
    final manages =
        (workspace != null &&
            AccessControl.isWorkspaceAdmin(
              workspace: workspace,
              githubId: githubId,
            )) ||
        AccessControl.isTeamLead(
          team: widget.team,
          githubId: githubId,
          githubUsername: user.githubUsername,
        );
    if (!manages) return;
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
    _persistReadState();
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
      showAppError(context, state.message);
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
      message.prActorLogin,
      message.taskTitle,
      message.milestoneTitle,
      message.milestoneHeadline,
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

  void _openMilestonesFromChat() {
    final workspace = _resolveWorkspace();
    if (workspace == null) {
      showAppSnackBar(
        context: context,
        message: 'That workspace is no longer available.',
        kind: AppSnackKind.info,
      );
      return;
    }
    context.openWorkspaceMilestones(workspace);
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
    await safeLaunchUrl(context, url);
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
    final tasksById = {
      for (final task in ref.watch(tasksProvider(_tasksKey)).tasks)
        task.id: task,
    };

    return BlocListener<WatchTeamMembersBloc, WatchTeamMembersState>(
      listener: (context, state) {
        if (state is WatchTeamMembersLoaded) {
          _ensureSelfInTeam(state.members);
        }
      },
      child: BlocListener<ChatBloc, ChatState>(
        listener: (context, chatState) {
          if (chatState is ChatLoaded) {
            final grew = chatState.messages.length > _lastMessageCount;
            final hadMessages = _lastMessageCount > 0;
            _lastMessageCount = chatState.messages.length;
            if (_landed && grew && hadMessages) {
              final nearBottom =
                  !_scrollController.hasClients ||
                  _scrollController.position.maxScrollExtent -
                          _scrollController.position.pixels <
                      80;
              if (nearBottom) _scrollToBottom();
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
            final canInitiateCall = user != null;

            return Scaffold(
              backgroundColor: AppColors.pageOf(context),
              resizeToAvoidBottomInset: true,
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
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppColors.pageOf(context),
                            AppColors.cardOf(context),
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
                                  key: const Key('chat_stream_error'),
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.wifi_off_rounded,
                                      color: AppColors.errorOf(context),
                                      size: 36,
                                    ),
                                    SizedBox(height: 12),
                                    Text(
                                      chatState.message,
                                      textAlign: TextAlign.center,
                                      softWrap: true,
                                      style: AppTextStyles.body.copyWith(
                                        color: AppColors.errorOf(context),
                                      ),
                                    ),
                                    SizedBox(height: 8),
                                    Text(
                                      'Could not load messages. Check your connection and try again.',
                                      textAlign: TextAlign.center,
                                      softWrap: true,
                                      style: AppTextStyles.caption.copyWith(
                                        color: AppColors.mutedOf(context),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    FilledButton(
                                      key: const Key('chat_stream_retry'),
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
                                            AppColors.primaryFillOf(context),
                                      ),
                                      child: Text(
                                        'Retry',
                                        style: AppTextStyles.button.copyWith(
                                          color: AppColors.onPrimaryFillOf(
                                            context,
                                          ),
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
                          final filteredMessages = loaded.messages.where((m) {
                            final task = tasksById[m.taskId];
                            if (!TaskChatVisibility.showsMessage(
                              m,
                              linkedToGitHub: task?.hasGitHubIssue,
                            )) {
                              return false;
                            }
                            return _messageMatchesSearch(
                              m.toChatMessage(currentUserId: currentUserId),
                            );
                          }).toList();

                          _visibleMessages = filteredMessages;
                          for (final message in filteredMessages) {
                            _keyFor(message.id);
                          }
                          if (!_landed && _readStateLoaded) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (!mounted) return;
                              _landOnMessages(filteredMessages);
                            });
                          }
                          final pendingMentions = _pendingMentionIds();

                          return Stack(
                            children: [
                              ChatMessageList(
                                messages: filteredMessages,
                                currentUserId: currentUserId,
                                scrollController: _scrollController,
                                emptyLabel: _searchQuery.isEmpty
                                    ? 'No messages yet.\nSay hello to the team.'
                                    : 'No messages match that search.',
                                onOpenTask: _openTaskFromChat,
                                onOpenMilestone: _openMilestonesFromChat,
                                onViewGitHub: _openExternalUrl,
                                tasksById: tasksById,
                                messageKeys: _messageKeys,
                              ),
                              if (pendingMentions.isNotEmpty)
                                Positioned(
                                  right: 16,
                                  bottom: 16,
                                  child: FloatingActionButton.extended(
                                    key: const Key('chat_mention_jump'),
                                    onPressed: _jumpToNextMention,
                                    icon: const Icon(Icons.alternate_email),
                                    label: Text('${pendingMentions.length}'),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                  SafeArea(
                    top: false,
                    child: BlocConsumer<MediaBloc, MediaState>(
                      listener: _handleMediaState,
                      builder: (context, mediaState) {
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (mediaState is MediaUploading)
                              MediaUploadBanner(kind: mediaState.kind),
                            const ChatSendFailureBanner(),
                            ChatInputBar(
                              teamName: teamName,
                              mentionUsernames: [
                                for (final member in members)
                                  if (member.githubUsername.trim().isNotEmpty)
                                    member.githubUsername,
                              ],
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

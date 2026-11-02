import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/repo_roles.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/chat/chat/chat_app_bar.dart';
import 'package:dev_hub/features/chat/chat/chat_input_bar.dart';
import 'package:dev_hub/features/chat/chat/chat_text_message_bubble.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/membership/bloc/membership_bloc.dart';
import 'package:dev_hub/features/membership/bloc/watch_team_members_bloc/watch_team_members_bloc.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/task_management/presentation/create_task_bottom_sheet.dart';
import 'package:dev_hub/features/task_management/presentation/team_tasks_screen.dart';
import 'package:dev_hub/features/task_management/providers/tasks_provider.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/teams_management/presentation/pages/team_info_screen.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Team chat room — chat-first shell; create task via attachment sheet.
class TeamChatScreen extends ConsumerStatefulWidget {
  final TeamEntity team;

  const TeamChatScreen({super.key, required this.team});

  @override
  ConsumerState<TeamChatScreen> createState() => _TeamChatScreenState();
}

class _TeamChatScreenState extends ConsumerState<TeamChatScreen> {
  late final List<ChatMessage> _messages;
  final ScrollController _scrollController = ScrollController();
  bool _ensureSelfRequested = false;

  @override
  void initState() {
    super.initState();
    _messages = _buildDummyMessages();
    context.read<WatchTeamMembersBloc>().add(
          WatchTeamMembersStarted(
            workspaceId: widget.team.workspaceId,
            teamId: widget.team.id.toString(),
          ),
        );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadTeamTasks();
      _scrollToBottom(animate: false);
    });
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
    _scrollController.dispose();
    super.dispose();
  }

  String get _tasksKey => teamTasksKey(
        workspaceId: widget.team.workspaceId,
        teamId: widget.team.id.toString(),
      );

  String get _owner => widget.team.resolvedOwner;

  String get _repo => widget.team.resolvedRepo;

  void _loadTeamTasks() {
    ref.read(tasksProvider(_tasksKey).notifier).loadTasks(
          owner: _owner,
          repo: _repo,
        );
  }

  List<ChatMessage> _buildDummyMessages() {
    final teamName =
        widget.team.name.isNotEmpty ? widget.team.name : 'the team';
    return [
      ChatMessage(
        id: 'dummy-1',
        senderName: 'Alex',
        time: '9:41 AM',
        isOutgoing: false,
        type: ChatMessageType.text,
        text: 'Hey $teamName — standup in 10?',
        status: ChatMessageStatus.read,
      ),
      ChatMessage(
        id: 'dummy-2',
        senderName: 'You',
        time: '9:42 AM',
        isOutgoing: true,
        type: ChatMessageType.text,
        text: 'On it. Reviewing the open PR first.',
        status: ChatMessageStatus.read,
      ),
      ChatMessage(
        id: 'dummy-3',
        senderName: 'Sam',
        time: '9:45 AM',
        isOutgoing: false,
        type: ChatMessageType.text,
        text: 'I dropped notes in the task board. Ping me if blocked.',
        status: ChatMessageStatus.read,
      ),
      ChatMessage(
        id: 'dummy-4',
        senderName: 'You',
        time: '9:47 AM',
        isOutgoing: true,
        type: ChatMessageType.text,
        text: 'Thanks — will sync after the call.',
        status: ChatMessageStatus.delivered,
      ),
    ];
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
    final now = DateTime.now();
    final timeStr = DateFormat('h:mm a').format(now);
    final newMessage = ChatMessage(
      id: 'msg-${now.millisecondsSinceEpoch}',
      senderName: 'You',
      time: timeStr,
      isOutgoing: true,
      type: ChatMessageType.text,
      text: text,
      status: ChatMessageStatus.read,
    );
    setState(() => _messages.add(newMessage));
    _scrollToBottom();
  }

  WorkspaceEntity? _resolveWorkspace() {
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

  void _openTeamInfo() {
    final workspace = _resolveWorkspace();
    if (workspace == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Workspace not found for this team')),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TeamInfoScreen(
          team: widget.team,
          workspace: workspace,
        ),
      ),
    );
  }

  void _openCreateTaskSheet() {
    CustomBottomSheet.show(
      context: context,
      child: CreateTaskBottomSheet(team: widget.team),
    );
  }

  void _openTasksScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TeamTasksScreen(team: widget.team)),
    );
  }

  int _liveMemberCount(WatchTeamMembersState membersState) {
    if (membersState is WatchTeamMembersLoaded) {
      return membersState.members.length;
    }
    return widget.team.memberCount;
  }

  @override
  Widget build(BuildContext context) {
    final teamName =
        widget.team.name.isNotEmpty ? widget.team.name : 'Frontend Team';

    return BlocListener<WatchTeamMembersBloc, WatchTeamMembersState>(
      listener: (context, state) {
        if (state is WatchTeamMembersLoaded) {
          _ensureSelfInTeam(state.members);
        }
      },
      child: BlocBuilder<WatchTeamMembersBloc, WatchTeamMembersState>(
        builder: (context, membersState) {
          final memberCount = _liveMemberCount(membersState);

          return Scaffold(
          backgroundColor: AppColors.surfaceContainerLow,
          appBar: ChatAppBar(
            team: widget.team,
            teamTitle: teamName,
            memberCount: memberCount,
            onTasksTap: _openTasksScreen,
            onInfoTap: _openTeamInfo,
            onCallTap: () => debugPrint('[TeamChat] start audio calling'),
            onVideoTap: () => debugPrint('[TeamChat] start video calling'),
          ),
          body: Column(
            children: [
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
                  child: ListView.builder(
                    controller: _scrollController,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.sm,
                      AppSpacing.md,
                      AppSpacing.md,
                    ),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      return ChatTextMessageBubble(message: _messages[index]);
                    },
                  ),
                ),
              ),
              ChatInputBar(
                teamName: teamName,
                onSendMessage: _handleSendMessage,
                onCreateTask: _openCreateTaskSheet,
              ),
            ],
          ),
        );
        },
      ),
    );
  }
}

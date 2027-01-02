import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/chat/chat/chat_app_bar.dart';
import 'package:dev_hub/features/chat/chat/chat_input_bar.dart';
import 'package:dev_hub/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:dev_hub/features/chat/presentation/widgets/chat_message_list.dart';
import 'package:dev_hub/features/chat/presentation/widgets/chat_send_failure_banner.dart';
import 'package:dev_hub/features/media/domain/entity/media_attachment_entity.dart';
import 'package:dev_hub/features/media/domain/entity/media_kind.dart';
import 'package:dev_hub/features/media/presentation/bloc/media_bloc.dart';
import 'package:dev_hub/features/media/presentation/widgets/image_source_sheet.dart';
import 'package:dev_hub/features/media/presentation/widgets/media_upload_banner.dart';
import 'package:dev_hub/features/media/presentation/widgets/voice_recording_bar.dart';
import 'package:dev_hub/features/membership/bloc/watch_members_bloc/watch_members_bloc.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/workspace/domain/announcement_posting.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Workspace announcement channel. Text, photos, and voice only.
class AnnouncementChatScreen extends ConsumerStatefulWidget {
  final WorkspaceEntity workspace;
  final String githubId;

  const AnnouncementChatScreen({
    super.key,
    required this.workspace,
    required this.githubId,
  });

  @override
  ConsumerState<AnnouncementChatScreen> createState() =>
      _AnnouncementChatScreenState();
}

class _AnnouncementChatScreenState extends ConsumerState<AnnouncementChatScreen> {
  final ScrollController _scrollController = ScrollController();
  int _lastMessageCount = 0;
  late final MediaBloc _mediaBloc;

  @override
  void initState() {
    super.initState();
    _mediaBloc = context.read<MediaBloc>();
    context.read<WatchMembersBloc>().add(
      WatchAllMembersEvent(widget.workspace.id),
    );
    context.read<ChatBloc>().add(
      ChatWatchStarted(
        workspaceId: widget.workspace.id,
        teamId: kAnnouncementChatScopeId,
        announcement: true,
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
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
        workspaceId: widget.workspace.id,
        teamId: kAnnouncementChatScopeId,
        senderId: user.id,
        senderName: displayName,
        senderAvatarUrl: user.avatarUrl,
        text: text,
        announcement: true,
      ),
    );
  }

  bool _ensureSignedIn() {
    final auth = context.read<AuthBloc>().state;
    if (auth is AuthenticatedState) return true;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Sign in to send messages')));
    return false;
  }

  String _currentUserId() {
    final auth = context.read<AuthBloc>().state;
    if (auth is AuthenticatedState) return auth.user.id;
    return '';
  }

  Future<void> _pickImage() async {
    if (!_ensureSignedIn()) return;
    final source = await ImageSourceSheet.show(context);
    if (source == null || !mounted) return;
    _mediaBloc.add(
      MediaImagePickRequested(
        source: source,
        workspaceId: widget.workspace.id,
        teamId: kAnnouncementChatScopeId,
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
        workspaceId: widget.workspace.id,
        teamId: kAnnouncementChatScopeId,
        userId: _currentUserId(),
      ),
    );
  }

  void _handleMediaState(BuildContext context, MediaState state) {
    if (state is MediaFailure) {
      showAppError(context, state.message);
    } else if (state is MediaUploaded &&
        state.workspaceId == widget.workspace.id &&
        state.teamId == kAnnouncementChatScopeId) {
      _sendMediaMessage(state.attachment);
    }
  }

  void _sendMediaMessage(MediaAttachmentEntity attachment) {
    if (attachment.kind == MediaKind.file) return;
    final auth = context.read<AuthBloc>().state;
    if (auth is! AuthenticatedState) return;
    final user = auth.user;
    final displayName = user.displayName.isNotEmpty
        ? user.displayName
        : user.githubUsername;
    context.read<ChatBloc>().add(
      ChatSendMediaRequested(
        workspaceId: widget.workspace.id,
        teamId: kAnnouncementChatScopeId,
        senderId: user.id,
        senderName: displayName,
        senderAvatarUrl: user.avatarUrl,
        type: attachment.kind.wireName,
        mediaUrl: attachment.url,
        fileName: attachment.fileName,
        fileSizeBytes: attachment.sizeBytes,
        mimeType: attachment.mimeType,
        durationMs: attachment.durationMs,
        announcement: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canPost = canPostAnnouncement(
      githubId: widget.githubId,
      adminId: widget.workspace.adminId,
      adminUids: widget.workspace.adminUids,
      memberUids: widget.workspace.memberUids,
      teamLeadIds: widget.workspace.teamLeadIds,
      posting: widget.workspace.announcementPosting,
    );

    return BlocListener<ChatBloc, ChatState>(
      listener: (context, chatState) {
        if (chatState is ChatLoaded) {
          final grew = chatState.messages.length > _lastMessageCount;
          _lastMessageCount = chatState.messages.length;
          if (grew) _scrollToBottom();
        }
      },
      child: BlocBuilder<WatchMembersBloc, WatchMembersState>(
        builder: (context, membersState) {
          final members = membersState is MembersLoaded &&
                  !membersState.isForOtherWorkspace(widget.workspace.id)
              ? membersState.members
              : <MemberEntity>[];
          final memberCount = members.isNotEmpty
              ? members.length
              : widget.workspace.memberUids.length;

          return Scaffold(
            key: const Key('announcement-chat'),
            backgroundColor: AppColors.pageOf(context),
            resizeToAvoidBottomInset: true,
            appBar: ChatAppBar(
              teamTitle: 'Announcements',
              memberCount: memberCount,
              backWorkspaceId: widget.workspace.id,
              showCallActions: false,
              infoMenuLabel: 'Announcement info',
              menuTooltip: 'More announcement options',
              onInfoTap: () => context.openAnnouncementInfo(widget.workspace),
            ),
            body: Column(
              children: [
                Expanded(
                  child: BlocBuilder<ChatBloc, ChatState>(
                    builder: (context, chatState) {
                      if (chatState is ChatLoading || chatState is ChatInitial) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (chatState is ChatFailure) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            child: Text(
                              chatState.message,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        );
                      }
                      final loaded = chatState as ChatLoaded;
                      final visible = announcementHistoryForMember(
                        loaded.messages
                            .where(
                              (message) => isAnnouncementChannelMessageType(
                                message.type,
                              ),
                            )
                            .toList(),
                      );
                      return ChatMessageList(
                        messages: visible,
                        currentUserId: _currentUserId(),
                        scrollController: _scrollController,
                        emptyLabel: 'No announcements yet.',
                      );
                    },
                  ),
                ),
                SafeArea(
                  top: false,
                  child: canPost
                      ? BlocConsumer<MediaBloc, MediaState>(
                          listener: _handleMediaState,
                          builder: (context, mediaState) {
                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (mediaState is MediaUploading)
                                  MediaUploadBanner(kind: mediaState.kind),
                                const ChatSendFailureBanner(),
                                ChatInputBar(
                                  teamName: 'Announcements',
                                  allowDocuments: false,
                                  mentionUsernames: [
                                    for (final member in members)
                                      if (member.githubUsername
                                          .trim()
                                          .isNotEmpty)
                                        member.githubUsername,
                                  ],
                                  onSendMessage: _handleSendMessage,
                                  onPickMedia: _pickImage,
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
                        )
                      : Padding(
                          key: const Key('announcement-composer-locked'),
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                          child: Text(
                            announcementPostingDeniedMessage(
                              widget.workspace.announcementPosting,
                            ),
                            textAlign: TextAlign.center,
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.mutedOf(context),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

import 'dart:async';

import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/features/chat/domain/entity/message_entity.dart';
import 'package:dev_hub/features/chat/domain/usecases/send_media_message_usecase.dart';
import 'package:dev_hub/features/chat/domain/usecases/send_text_message_usecase.dart';
import 'package:dev_hub/features/chat/domain/usecases/watch_messages_usecase.dart';
import 'package:dev_hub/features/chat/params/chat_params.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'chat_event.dart';
part 'chat_state.dart';

class ChatBloc extends Bloc<ChatEvent, ChatState> {
  final WatchMessagesUseCase watchMessagesUseCase;
  final SendTextMessageUseCase sendTextMessageUseCase;
  final SendMediaMessageUseCase sendMediaMessageUseCase;
  StreamSubscription<List<MessageEntity>>? _messagesSub;
  int _clientMessageSeq = 0;

  /// Stable client-side id assigned before the first write so retries reuse it.
  String _allocateClientMessageId() {
    _clientMessageSeq += 1;
    return 'c_${DateTime.now().toUtc().microsecondsSinceEpoch}_$_clientMessageSeq';
  }

  ChatBloc({
    required this.watchMessagesUseCase,
    required this.sendTextMessageUseCase,
    required this.sendMediaMessageUseCase,
  }) : super(ChatInitial()) {
    on<ChatWatchStarted>(_onWatchStarted);
    on<ChatSendTextRequested>(_onSendText);
    on<ChatSendMediaRequested>(_onSendMedia);
    on<ChatRetrySendRequested>(_onRetrySend);
    on<ChatDismissSendError>(_onDismissSendError);
    on<_ChatMessagesUpdated>(_onMessagesUpdated);
    on<_ChatStreamFailed>(_onStreamFailed);
  }

  Future<void> _onWatchStarted(
    ChatWatchStarted event,
    Emitter<ChatState> emit,
  ) async {
    await _messagesSub?.cancel();
    _messagesSub = null;
    emit(ChatLoading());

    final result = await watchMessagesUseCase(
      WatchMessagesParams(
        workspaceId: event.workspaceId,
        teamId: event.teamId,
        announcement: event.announcement,
      ),
    );

    result.fold((failure) => emit(ChatFailure(failureMessage(failure))), (
      stream,
    ) {
      _messagesSub = stream.listen(
        (messages) {
          if (!isClosed) {
            add(
              _ChatMessagesUpdated(
                messages: messages,
                workspaceId: event.workspaceId,
                teamId: event.teamId,
              ),
            );
          }
        },
        onError: (Object error) {
          if (!isClosed) {
            add(_ChatStreamFailed(failureMessage(error)));
          }
        },
      );
    });
  }

  void _onMessagesUpdated(_ChatMessagesUpdated event, Emitter<ChatState> emit) {
    final current = state;
    final loaded = current is ChatLoaded ? current : null;
    emit(
      ChatLoaded(
        messages: event.messages,
        workspaceId: event.workspaceId,
        teamId: event.teamId,
        isSending: loaded?.isSending ?? false,
        sendError: loaded?.sendError,
        pendingRetry: loaded?.pendingRetry,
      ),
    );
  }

  void _onStreamFailed(_ChatStreamFailed event, Emitter<ChatState> emit) {
    emit(ChatFailure(event.message));
  }

  Future<void> _onSendText(
    ChatSendTextRequested event,
    Emitter<ChatState> emit,
  ) async {
    final current = state;
    if (current is ChatLoaded) {
      emit(current.copyWith(isSending: true, clearSendError: true));
    }

    final messageId = (event.messageId != null && event.messageId!.isNotEmpty)
        ? event.messageId!
        : _allocateClientMessageId();

    final result = await sendTextMessageUseCase(
      SendTextMessageParams(
        workspaceId: event.workspaceId,
        teamId: event.teamId,
        senderId: event.senderId,
        senderName: event.senderName,
        senderAvatarUrl: event.senderAvatarUrl,
        text: event.text,
        messageId: messageId,
        isRetry: event.isRetry,
        announcement: event.announcement,
      ),
    );

    result.fold(
      (failure) {
        final loaded = state;
        if (loaded is ChatLoaded) {
          emit(
            loaded.copyWith(
              isSending: false,
              sendError: failureMessage(failure),
              pendingRetry: ChatFailedTextSend(
                SendTextMessageParams(
                  workspaceId: event.workspaceId,
                  teamId: event.teamId,
                  senderId: event.senderId,
                  senderName: event.senderName,
                  senderAvatarUrl: event.senderAvatarUrl,
                  text: event.text,
                  messageId: messageId,
                  announcement: event.announcement,
                ),
              ),
            ),
          );
        }
      },
      (_) {
        final loaded = state;
        if (loaded is ChatLoaded) {
          emit(
            loaded.copyWith(
              isSending: false,
              clearSendError: true,
              clearPendingRetry: true,
            ),
          );
        }
      },
    );
  }

  Future<void> _onSendMedia(
    ChatSendMediaRequested event,
    Emitter<ChatState> emit,
  ) async {
    final current = state;
    if (current is ChatLoaded) {
      emit(current.copyWith(isSending: true, clearSendError: true));
    }

    final messageId = (event.messageId != null && event.messageId!.isNotEmpty)
        ? event.messageId!
        : _allocateClientMessageId();

    final result = await sendMediaMessageUseCase(
      SendMediaMessageParams(
        workspaceId: event.workspaceId,
        teamId: event.teamId,
        senderId: event.senderId,
        senderName: event.senderName,
        senderAvatarUrl: event.senderAvatarUrl,
        type: event.type,
        mediaUrl: event.mediaUrl,
        fileName: event.fileName,
        fileSizeBytes: event.fileSizeBytes,
        mimeType: event.mimeType,
        durationMs: event.durationMs,
        messageId: messageId,
        isRetry: event.isRetry,
        announcement: event.announcement,
      ),
    );

    result.fold(
      (failure) {
        final loaded = state;
        if (loaded is ChatLoaded) {
          emit(
            loaded.copyWith(
              isSending: false,
              sendError: failureMessage(failure),
              pendingRetry: ChatFailedMediaSend(
                SendMediaMessageParams(
                  workspaceId: event.workspaceId,
                  teamId: event.teamId,
                  senderId: event.senderId,
                  senderName: event.senderName,
                  senderAvatarUrl: event.senderAvatarUrl,
                  type: event.type,
                  mediaUrl: event.mediaUrl,
                  fileName: event.fileName,
                  fileSizeBytes: event.fileSizeBytes,
                  mimeType: event.mimeType,
                  durationMs: event.durationMs,
                  messageId: messageId,
                  announcement: event.announcement,
                ),
              ),
            ),
          );
        }
      },
      (_) {
        final loaded = state;
        if (loaded is ChatLoaded) {
          emit(
            loaded.copyWith(
              isSending: false,
              clearSendError: true,
              clearPendingRetry: true,
            ),
          );
        }
      },
    );
  }

  Future<void> _onRetrySend(
    ChatRetrySendRequested event,
    Emitter<ChatState> emit,
  ) async {
    final loaded = state;
    if (loaded is! ChatLoaded || loaded.pendingRetry == null) return;
    final pending = loaded.pendingRetry!;
    if (pending is ChatFailedTextSend) {
      add(
        ChatSendTextRequested(
          workspaceId: pending.params.workspaceId,
          teamId: pending.params.teamId,
          senderId: pending.params.senderId,
          senderName: pending.params.senderName,
          senderAvatarUrl: pending.params.senderAvatarUrl,
          text: pending.params.text,
          messageId: pending.params.messageId,
          isRetry: true,
          announcement: pending.params.announcement,
        ),
      );
    } else if (pending is ChatFailedMediaSend) {
      final p = pending.params;
      add(
        ChatSendMediaRequested(
          workspaceId: p.workspaceId,
          teamId: p.teamId,
          senderId: p.senderId,
          senderName: p.senderName,
          senderAvatarUrl: p.senderAvatarUrl,
          type: p.type,
          mediaUrl: p.mediaUrl,
          fileName: p.fileName,
          fileSizeBytes: p.fileSizeBytes,
          mimeType: p.mimeType,
          durationMs: p.durationMs,
          messageId: p.messageId,
          isRetry: true,
          announcement: p.announcement,
        ),
      );
    }
  }

  void _onDismissSendError(
    ChatDismissSendError event,
    Emitter<ChatState> emit,
  ) {
    final loaded = state;
    if (loaded is ChatLoaded) {
      emit(loaded.copyWith(clearSendError: true, clearPendingRetry: true));
    }
  }

  @override
  Future<void> close() async {
    await _messagesSub?.cancel();
    return super.close();
  }
}

/// Internal stream fan-in so [ChatSendTextRequested] is not blocked by
/// `emit.forEach`.
final class _ChatMessagesUpdated extends ChatEvent {
  final List<MessageEntity> messages;
  final String workspaceId;
  final String teamId;

  const _ChatMessagesUpdated({
    required this.messages,
    required this.workspaceId,
    required this.teamId,
  });

  @override
  List<Object?> get props => [messages, workspaceId, teamId];
}

final class _ChatStreamFailed extends ChatEvent {
  final String message;

  const _ChatStreamFailed(this.message);

  @override
  List<Object?> get props => [message];
}

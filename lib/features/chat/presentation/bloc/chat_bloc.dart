import 'dart:async';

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
  final WatchMessagesUseCase _watchMessagesUseCase;
  final SendTextMessageUseCase _sendTextMessageUseCase;
  final SendMediaMessageUseCase _sendMediaMessageUseCase;
  StreamSubscription<List<MessageEntity>>? _messagesSub;

  ChatBloc({
    required WatchMessagesUseCase watchMessagesUseCase,
    required SendTextMessageUseCase sendTextMessageUseCase,
    required this._sendMediaMessageUseCase,
  })  : _watchMessagesUseCase = watchMessagesUseCase,
        _sendTextMessageUseCase = sendTextMessageUseCase,
        super(ChatInitial()) {
    on<ChatWatchStarted>(_onWatchStarted);
    on<ChatSendTextRequested>(_onSendText);
    on<ChatSendMediaRequested>(_onSendMedia);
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

    final result = await _watchMessagesUseCase(
      WatchMessagesParams(
        workspaceId: event.workspaceId,
        teamId: event.teamId,
      ),
    );

    result.fold(
      (failure) => emit(ChatFailure(failure.message)),
      (stream) {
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
              add(_ChatStreamFailed(error.toString()));
            }
          },
        );
      },
    );
  }

  void _onMessagesUpdated(
    _ChatMessagesUpdated event,
    Emitter<ChatState> emit,
  ) {
    final current = state;
    final sending = current is ChatLoaded ? current.isSending : false;
    emit(
      ChatLoaded(
        messages: event.messages,
        workspaceId: event.workspaceId,
        teamId: event.teamId,
        isSending: sending,
      ),
    );
  }

  void _onStreamFailed(
    _ChatStreamFailed event,
    Emitter<ChatState> emit,
  ) {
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

    final result = await _sendTextMessageUseCase(
      SendTextMessageParams(
        workspaceId: event.workspaceId,
        teamId: event.teamId,
        senderId: event.senderId,
        senderName: event.senderName,
        senderAvatarUrl: event.senderAvatarUrl,
        text: event.text,
      ),
    );

    result.fold(
      (failure) {
        final loaded = state;
        if (loaded is ChatLoaded) {
          emit(loaded.copyWith(isSending: false, sendError: failure.message));
        }
      },
      (_) {
        final loaded = state;
        if (loaded is ChatLoaded) {
          emit(loaded.copyWith(isSending: false, clearSendError: true));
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

    final result = await _sendMediaMessageUseCase(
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
      ),
    );

    result.fold(
      (failure) {
        final loaded = state;
        if (loaded is ChatLoaded) {
          emit(loaded.copyWith(isSending: false, sendError: failure.message));
        }
      },
      (_) {
        final loaded = state;
        if (loaded is ChatLoaded) {
          emit(loaded.copyWith(isSending: false, clearSendError: true));
        }
      },
    );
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

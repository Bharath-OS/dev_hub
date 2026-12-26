part of 'chat_bloc.dart';

sealed class ChatState extends Equatable {
  const ChatState();

  @override
  List<Object?> get props => [];
}

final class ChatInitial extends ChatState {}

final class ChatLoading extends ChatState {}

sealed class ChatFailedSend extends Equatable {
  const ChatFailedSend();

  @override
  List<Object?> get props => [];
}

final class ChatFailedTextSend extends ChatFailedSend {
  final SendTextMessageParams params;

  const ChatFailedTextSend(this.params);

  @override
  List<Object?> get props => [params];
}

final class ChatFailedMediaSend extends ChatFailedSend {
  final SendMediaMessageParams params;

  const ChatFailedMediaSend(this.params);

  @override
  List<Object?> get props => [params];
}

final class ChatLoaded extends ChatState {
  final List<MessageEntity> messages;
  final String workspaceId;
  final String teamId;
  final bool isSending;
  final String? sendError;
  final ChatFailedSend? pendingRetry;

  const ChatLoaded({
    required this.messages,
    required this.workspaceId,
    required this.teamId,
    this.isSending = false,
    this.sendError,
    this.pendingRetry,
  });

  ChatLoaded copyWith({
    List<MessageEntity>? messages,
    String? workspaceId,
    String? teamId,
    bool? isSending,
    String? sendError,
    ChatFailedSend? pendingRetry,
    bool clearSendError = false,
    bool clearPendingRetry = false,
  }) {
    return ChatLoaded(
      messages: messages ?? this.messages,
      workspaceId: workspaceId ?? this.workspaceId,
      teamId: teamId ?? this.teamId,
      isSending: isSending ?? this.isSending,
      sendError: clearSendError ? null : (sendError ?? this.sendError),
      pendingRetry:
          clearPendingRetry ? null : (pendingRetry ?? this.pendingRetry),
    );
  }

  @override
  List<Object?> get props => [
        messages,
        workspaceId,
        teamId,
        isSending,
        sendError,
        pendingRetry,
      ];
}

final class ChatFailure extends ChatState {
  final String message;

  const ChatFailure(this.message);

  @override
  List<Object?> get props => [message];
}

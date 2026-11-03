part of 'chat_bloc.dart';

sealed class ChatState extends Equatable {
  const ChatState();

  @override
  List<Object?> get props => [];
}

final class ChatInitial extends ChatState {}

final class ChatLoading extends ChatState {}

final class ChatLoaded extends ChatState {
  final List<MessageEntity> messages;
  final String workspaceId;
  final String teamId;
  final bool isSending;
  final String? sendError;

  const ChatLoaded({
    required this.messages,
    required this.workspaceId,
    required this.teamId,
    this.isSending = false,
    this.sendError,
  });

  ChatLoaded copyWith({
    List<MessageEntity>? messages,
    String? workspaceId,
    String? teamId,
    bool? isSending,
    String? sendError,
    bool clearSendError = false,
  }) {
    return ChatLoaded(
      messages: messages ?? this.messages,
      workspaceId: workspaceId ?? this.workspaceId,
      teamId: teamId ?? this.teamId,
      isSending: isSending ?? this.isSending,
      sendError: clearSendError ? null : (sendError ?? this.sendError),
    );
  }

  @override
  List<Object?> get props => [
        messages,
        workspaceId,
        teamId,
        isSending,
        sendError,
      ];
}

final class ChatFailure extends ChatState {
  final String message;

  const ChatFailure(this.message);

  @override
  List<Object?> get props => [message];
}

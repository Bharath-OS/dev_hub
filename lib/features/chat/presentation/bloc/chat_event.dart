part of 'chat_bloc.dart';

sealed class ChatEvent extends Equatable {
  const ChatEvent();

  @override
  List<Object?> get props => [];
}

final class ChatWatchStarted extends ChatEvent {
  final String workspaceId;
  final String teamId;

  const ChatWatchStarted({
    required this.workspaceId,
    required this.teamId,
  });

  @override
  List<Object?> get props => [workspaceId, teamId];
}

final class ChatSendTextRequested extends ChatEvent {
  final String workspaceId;
  final String teamId;
  final String senderId;
  final String senderName;
  final String? senderAvatarUrl;
  final String text;

  const ChatSendTextRequested({
    required this.workspaceId,
    required this.teamId,
    required this.senderId,
    required this.senderName,
    required this.text,
    this.senderAvatarUrl,
  });

  @override
  List<Object?> get props => [
        workspaceId,
        teamId,
        senderId,
        senderName,
        senderAvatarUrl,
        text,
      ];
}

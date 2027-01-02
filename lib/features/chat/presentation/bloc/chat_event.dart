part of 'chat_bloc.dart';

sealed class ChatEvent extends Equatable {
  const ChatEvent();

  @override
  List<Object?> get props => [];
}

final class ChatWatchStarted extends ChatEvent {
  final String workspaceId;
  final String teamId;
  final bool announcement;

  const ChatWatchStarted({
    required this.workspaceId,
    required this.teamId,
    this.announcement = false,
  });

  @override
  List<Object?> get props => [workspaceId, teamId, announcement];
}

final class ChatSendTextRequested extends ChatEvent {
  final String workspaceId;
  final String teamId;
  final String senderId;
  final String senderName;
  final String? senderAvatarUrl;
  final String text;
  final String? messageId;
  final bool isRetry;
  final bool announcement;

  const ChatSendTextRequested({
    required this.workspaceId,
    required this.teamId,
    required this.senderId,
    required this.senderName,
    required this.text,
    this.senderAvatarUrl,
    this.messageId,
    this.isRetry = false,
    this.announcement = false,
  });

  @override
  List<Object?> get props => [
        workspaceId,
        teamId,
        senderId,
        senderName,
        senderAvatarUrl,
        text,
        messageId,
        isRetry,
        announcement,
      ];
}

final class ChatSendMediaRequested extends ChatEvent {
  final String workspaceId;
  final String teamId;
  final String senderId;
  final String senderName;
  final String? senderAvatarUrl;
  final String type;
  final String mediaUrl;
  final String fileName;
  final int fileSizeBytes;
  final String mimeType;
  final int? durationMs;
  final String? messageId;
  final bool isRetry;
  final bool announcement;

  const ChatSendMediaRequested({
    required this.workspaceId,
    required this.teamId,
    required this.senderId,
    required this.senderName,
    required this.type,
    required this.mediaUrl,
    required this.fileName,
    required this.fileSizeBytes,
    required this.mimeType,
    this.senderAvatarUrl,
    this.durationMs,
    this.messageId,
    this.isRetry = false,
    this.announcement = false,
  });

  @override
  List<Object?> get props => [
        workspaceId,
        teamId,
        senderId,
        senderName,
        senderAvatarUrl,
        type,
        mediaUrl,
        fileName,
        fileSizeBytes,
        mimeType,
        durationMs,
        messageId,
        isRetry,
        announcement,
      ];
}

/// Replays the most recent failed text or media send.
final class ChatRetrySendRequested extends ChatEvent {
  const ChatRetrySendRequested();
}

/// Clears the inline send error without retrying.
final class ChatDismissSendError extends ChatEvent {
  const ChatDismissSendError();
}
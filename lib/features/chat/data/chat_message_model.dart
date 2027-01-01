import 'package:dev_hub/features/chat/domain/entity/task_status_chat_details.dart';

enum ChatMessageType {
  text,
  pullRequest,
  taskCreated,
  taskStatusChanged,
  milestoneCompleted,
  audio,
  image,
  file,
}

enum ChatMessageStatus {
  sending,
  sent,
  delivered,
  read,
}

class ChatMessage {
  final String id;
  final String senderName;
  final String? senderAvatarUrl;
  final String time;
  final bool isOutgoing;
  final ChatMessageType type;
  final String? text;
  final ChatMessageStatus status;

  // Pull Request details
  final String? prEvent;
  final int? prNumber;
  final String? prTitle;
  final String? prTask;
  final String? prUrl;
  final String? prActorLogin;

  // Audio details
  final String? audioDuration;
  final List<double>? waveform;

  // Media details (image / file / audio)
  final String? mediaUrl;
  final String? fileName;
  final int? fileSizeBytes;
  final String? mimeType;
  final int? durationMs;

  // Task card details
  final String? taskId;
  final String? taskTitle;
  final List<String> assigneeLogins;
  final TaskStatusChatDetails? taskStatus;
  final String? milestoneId;
  final String? milestoneTitle;
  final String? milestoneHeadline;

  const ChatMessage({
    required this.id,
    required this.senderName,
    this.senderAvatarUrl,
    required this.time,
    required this.isOutgoing,
    required this.type,
    this.text,
    this.status = ChatMessageStatus.read,
    this.prEvent,
    this.prNumber,
    this.prTitle,
    this.prTask,
    this.prUrl,
    this.prActorLogin,
    this.audioDuration,
    this.waveform,
    this.mediaUrl,
    this.fileName,
    this.fileSizeBytes,
    this.mimeType,
    this.durationMs,
    this.taskId,
    this.taskTitle,
    this.assigneeLogins = const [],
    this.taskStatus,
    this.milestoneId,
    this.milestoneTitle,
    this.milestoneHeadline,
  });

  ChatMessage copyWith({
    String? id,
    String? senderName,
    String? senderAvatarUrl,
    String? time,
    bool? isOutgoing,
    ChatMessageType? type,
    String? text,
    ChatMessageStatus? status,
    String? prEvent,
    int? prNumber,
    String? prTitle,
    String? prTask,
    String? prUrl,
    String? prActorLogin,
    String? audioDuration,
    List<double>? waveform,
    String? mediaUrl,
    String? fileName,
    int? fileSizeBytes,
    String? mimeType,
    int? durationMs,
    String? taskId,
    String? taskTitle,
    List<String>? assigneeLogins,
    TaskStatusChatDetails? taskStatus,
    String? milestoneId,
    String? milestoneTitle,
    String? milestoneHeadline,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      senderName: senderName ?? this.senderName,
      senderAvatarUrl: senderAvatarUrl ?? this.senderAvatarUrl,
      time: time ?? this.time,
      isOutgoing: isOutgoing ?? this.isOutgoing,
      type: type ?? this.type,
      text: text ?? this.text,
      status: status ?? this.status,
      prEvent: prEvent ?? this.prEvent,
      prNumber: prNumber ?? this.prNumber,
      prTitle: prTitle ?? this.prTitle,
      prTask: prTask ?? this.prTask,
      prUrl: prUrl ?? this.prUrl,
      prActorLogin: prActorLogin ?? this.prActorLogin,
      audioDuration: audioDuration ?? this.audioDuration,
      waveform: waveform ?? this.waveform,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      fileName: fileName ?? this.fileName,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      mimeType: mimeType ?? this.mimeType,
      durationMs: durationMs ?? this.durationMs,
      taskId: taskId ?? this.taskId,
      taskTitle: taskTitle ?? this.taskTitle,
      assigneeLogins: assigneeLogins ?? this.assigneeLogins,
      taskStatus: taskStatus ?? this.taskStatus,
      milestoneId: milestoneId ?? this.milestoneId,
      milestoneTitle: milestoneTitle ?? this.milestoneTitle,
      milestoneHeadline: milestoneHeadline ?? this.milestoneHeadline,
    );
  }

  /// Initial sample messages reflecting the Figma design screenshot
  static List<ChatMessage> getInitialMessages() {
    return [
      const ChatMessage(
        id: 'msg-1',
        senderName: 'Arjun Patel',
        senderAvatarUrl:
            'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=150',
        time: '9:28 AM',
        isOutgoing: false,
        type: ChatMessageType.text,
        text:
            'I pushed the new authentication flow. Please review when you get a chance.',
      ),
      const ChatMessage(
        id: 'msg-2',
        senderName: 'You',
        time: '9:30 AM',
        isOutgoing: true,
        type: ChatMessageType.text,
        text: 'Nice work! Reviewing it now.',
        status: ChatMessageStatus.read,
      ),
      const ChatMessage(
        id: 'msg-3',
        senderName: 'GitHub Bot',
        time: '9:31 AM',
        isOutgoing: false,
        type: ChatMessageType.pullRequest,
        prTitle: 'feat: implement GitHub OAuth login',
        prTask: 'Task #42 - Build Login Screen',
        prUrl: 'https://github.com/devhub/frontend-team/pull/42',
      ),
      const ChatMessage(
        id: 'msg-4',
        senderName: 'Meera Singh',
        senderAvatarUrl:
            'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=150',
        time: '10:02 AM',
        isOutgoing: false,
        type: ChatMessageType.text,
        text: 'Looks good overall, Left a few comments.',
      ),
      ChatMessage(
        id: 'msg-5',
        senderName: 'Rohan Kumar',
        senderAvatarUrl:
            'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=150',
        time: '10:44 AM',
        isOutgoing: false,
        type: ChatMessageType.audio,
        audioDuration: '0:12',
        waveform: [
          0.35,
          0.45,
          0.3,
          0.85,
          0.95,
          0.4,
          0.9,
          0.3,
          0.5,
          0.25,
          0.95,
          0.6,
          0.8,
          0.35,
          0.7,
          0.4,
          0.85,
          0.6,
          1.0,
          0.45,
          0.75,
          0.3,
        ],
      ),
    ];
  }
}

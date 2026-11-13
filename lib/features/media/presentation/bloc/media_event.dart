part of 'media_bloc.dart';

sealed class MediaEvent extends Equatable {
  const MediaEvent();

  @override
  List<Object?> get props => [];
}

final class MediaImagePickRequested extends MediaEvent {
  final MediaPickSource source;
  final String workspaceId;
  final String teamId;
  final String userId;

  const MediaImagePickRequested({
    required this.source,
    required this.workspaceId,
    required this.teamId,
    required this.userId,
  });

  @override
  List<Object?> get props => [source, workspaceId, teamId, userId];
}

final class MediaDocumentPickRequested extends MediaEvent {
  final String workspaceId;
  final String teamId;
  final String userId;

  const MediaDocumentPickRequested({
    required this.workspaceId,
    required this.teamId,
    required this.userId,
  });

  @override
  List<Object?> get props => [workspaceId, teamId, userId];
}

final class MediaRecordingStarted extends MediaEvent {
  const MediaRecordingStarted();
}

/// Stops the recording and uploads it.
final class MediaRecordingFinished extends MediaEvent {
  final String workspaceId;
  final String teamId;
  final String userId;

  const MediaRecordingFinished({
    required this.workspaceId,
    required this.teamId,
    required this.userId,
  });

  @override
  List<Object?> get props => [workspaceId, teamId, userId];
}

final class MediaRecordingCancelled extends MediaEvent {
  const MediaRecordingCancelled();
}

/// Downloads a document and opens it with an external app.
final class MediaDocumentOpenRequested extends MediaEvent {
  final String url;
  final String fileName;
  final String? mimeType;

  const MediaDocumentOpenRequested({
    required this.url,
    required this.fileName,
    this.mimeType,
  });

  @override
  List<Object?> get props => [url, fileName, mimeType];
}

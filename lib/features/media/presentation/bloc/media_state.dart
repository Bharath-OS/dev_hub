part of 'media_bloc.dart';

sealed class MediaState extends Equatable {
  const MediaState();

  @override
  List<Object?> get props => [];
}

final class MediaInitial extends MediaState {
  const MediaInitial();
}

final class MediaRecording extends MediaState {
  final DateTime startedAt;

  const MediaRecording({required this.startedAt});

  @override
  List<Object?> get props => [startedAt];
}

final class MediaUploading extends MediaState {
  final MediaKind kind;

  const MediaUploading(this.kind);

  @override
  List<Object?> get props => [kind];
}

/// A document is being downloaded so it can be opened externally.
final class MediaDocumentOpening extends MediaState {
  final String url;

  const MediaDocumentOpening(this.url);

  @override
  List<Object?> get props => [url];
}

final class MediaUploaded extends MediaState {
  final MediaAttachmentEntity attachment;
  final String workspaceId;
  final String teamId;

  const MediaUploaded({
    required this.attachment,
    required this.workspaceId,
    required this.teamId,
  });

  @override
  List<Object?> get props => [
        attachment.url,
        attachment.fileName,
        workspaceId,
        teamId,
      ];
}

final class MediaFailure extends MediaState {
  final String message;

  const MediaFailure(this.message);

  @override
  List<Object?> get props => [message];
}
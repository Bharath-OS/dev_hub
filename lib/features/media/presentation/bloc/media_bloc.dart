import 'package:dev_hub/core/usecases/usecase.dart';
import 'package:dev_hub/features/media/domain/entity/media_attachment_entity.dart';
import 'package:dev_hub/features/media/domain/entity/media_kind.dart';
import 'package:dev_hub/features/media/domain/entity/picked_media_entity.dart';
import 'package:dev_hub/features/media/domain/usecases/cancel_voice_recording_usecase.dart';
import 'package:dev_hub/features/media/domain/usecases/open_document_usecase.dart';
import 'package:dev_hub/features/media/domain/usecases/pick_document_usecase.dart';
import 'package:dev_hub/features/media/domain/usecases/pick_image_usecase.dart';
import 'package:dev_hub/features/media/domain/usecases/start_voice_recording_usecase.dart';
import 'package:dev_hub/features/media/domain/usecases/stop_voice_recording_usecase.dart';
import 'package:dev_hub/features/media/domain/usecases/upload_media_usecase.dart';
import 'package:dev_hub/features/media/params/media_params.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'media_event.dart';
part 'media_state.dart';

/// Picks / records media and uploads it. The resulting [MediaUploaded] state is
/// consumed by the chat screen, which hands the attachment to the chat bloc.
class MediaBloc extends Bloc<MediaEvent, MediaState> {
  final PickImageUseCase _pickImageUseCase;
  final PickDocumentUseCase _pickDocumentUseCase;
  final StartVoiceRecordingUseCase _startVoiceRecordingUseCase;
  final StopVoiceRecordingUseCase _stopVoiceRecordingUseCase;
  final CancelVoiceRecordingUseCase _cancelVoiceRecordingUseCase;
  final UploadMediaUseCase _uploadMediaUseCase;
  final OpenDocumentUseCase _openDocumentUseCase;

  MediaBloc({
    required this._pickImageUseCase,
    required this._pickDocumentUseCase,
    required this._startVoiceRecordingUseCase,
    required this._stopVoiceRecordingUseCase,
    required this._cancelVoiceRecordingUseCase,
    required this._uploadMediaUseCase,
    required this._openDocumentUseCase,
  }) : super(const MediaInitial()) {
    on<MediaImagePickRequested>(_onImagePickRequested);
    on<MediaDocumentPickRequested>(_onDocumentPickRequested);
    on<MediaRecordingStarted>(_onRecordingStarted);
    on<MediaRecordingFinished>(_onRecordingFinished);
    on<MediaRecordingCancelled>(_onRecordingCancelled);
    on<MediaDocumentOpenRequested>(_onDocumentOpenRequested);
  }

  bool get _isBusy => state is MediaUploading || state is MediaRecording;

  Future<void> _onImagePickRequested(
    MediaImagePickRequested event,
    Emitter<MediaState> emit,
  ) async {
    if (_isBusy) return;
    final result = await _pickImageUseCase(event.source);
    await result.fold(
      (failure) async => _emitFailure(emit, failure.message),
      (picked) => _uploadPicked(
        picked,
        workspaceId: event.workspaceId,
        teamId: event.teamId,
        userId: event.userId,
        emit: emit,
      ),
    );
  }

  Future<void> _onDocumentPickRequested(
    MediaDocumentPickRequested event,
    Emitter<MediaState> emit,
  ) async {
    if (_isBusy) return;
    final result = await _pickDocumentUseCase(NoParams());
    await result.fold(
      (failure) async => _emitFailure(emit, failure.message),
      (picked) => _uploadPicked(
        picked,
        workspaceId: event.workspaceId,
        teamId: event.teamId,
        userId: event.userId,
        emit: emit,
      ),
    );
  }

  Future<void> _onRecordingStarted(
    MediaRecordingStarted event,
    Emitter<MediaState> emit,
  ) async {
    if (_isBusy) return;
    final result = await _startVoiceRecordingUseCase(NoParams());
    result.fold(
      (failure) => _emitFailure(emit, failure.message),
      (_) => emit(MediaRecording(startedAt: DateTime.now())),
    );
  }

  Future<void> _onRecordingFinished(
    MediaRecordingFinished event,
    Emitter<MediaState> emit,
  ) async {
    if (state is! MediaRecording) return;
    final result = await _stopVoiceRecordingUseCase(NoParams());
    await result.fold(
      (failure) async => _emitFailure(emit, failure.message),
      (picked) async {
        if (picked == null) {
          _emitFailure(emit, 'Recording was too short');
          return;
        }
        await _uploadPicked(
          picked,
          workspaceId: event.workspaceId,
          teamId: event.teamId,
          userId: event.userId,
          emit: emit,
        );
      },
    );
  }

  Future<void> _onRecordingCancelled(
    MediaRecordingCancelled event,
    Emitter<MediaState> emit,
  ) async {
    if (state is! MediaRecording) return;
    await _cancelVoiceRecordingUseCase(NoParams());
    emit(const MediaInitial());
  }

  Future<void> _onDocumentOpenRequested(
    MediaDocumentOpenRequested event,
    Emitter<MediaState> emit,
  ) async {
    if (state is MediaDocumentOpening) return;
    // Don't disturb an ongoing recording or upload; only show progress when idle.
    final wasIdle = state is MediaInitial;
    if (wasIdle) emit(MediaDocumentOpening(event.url));

    final result = await _openDocumentUseCase(
      OpenDocumentParams(
        url: event.url,
        fileName: event.fileName,
        mimeType: event.mimeType,
      ),
    );
    if (state is! MediaDocumentOpening) return;
    result.fold(
      (failure) => _emitFailure(emit, failure.message),
      (_) => emit(const MediaInitial()),
    );
  }

  Future<void> _uploadPicked(
    PickedMediaEntity? picked, {
    required String workspaceId,
    required String teamId,
    required String userId,
    required Emitter<MediaState> emit,
  }) async {
    if (picked == null) {
      emit(const MediaInitial());
      return;
    }
    emit(MediaUploading(picked.kind));
    final result = await _uploadMediaUseCase(
      UploadMediaParams(
        media: picked,
        workspaceId: workspaceId,
        teamId: teamId,
        userId: userId,
      ),
    );
    result.fold(
      (failure) => _emitFailure(emit, failure.message),
      (attachment) {
        emit(
          MediaUploaded(
            attachment: attachment,
            workspaceId: workspaceId,
            teamId: teamId,
          ),
        );
        emit(const MediaInitial());
      },
    );
  }

  /// Emits the failure and returns to [MediaInitial] so that the same message
  /// can be surfaced again on a later attempt.
  void _emitFailure(Emitter<MediaState> emit, String message) {
    emit(MediaFailure(message));
    emit(const MediaInitial());
  }
}
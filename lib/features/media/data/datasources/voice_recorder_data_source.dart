import 'dart:io';

import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/media/data/models/picked_media_model.dart';
import 'package:dev_hub/features/media/domain/entity/media_kind.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

abstract interface class VoiceRecorderDataSource {
  Future<void> start();

  Future<PickedMediaModel?> stop();

  Future<void> cancel();
}

class VoiceRecorderDataSourceImpl implements VoiceRecorderDataSource {
  static const int _minDurationMs = 1000;

  final AudioRecorder _recorder;
  DateTime? _startedAt;

  VoiceRecorderDataSourceImpl(this._recorder);

  @override
  Future<void> start() async {
    if (!await _recorder.hasPermission()) {
      throw Failure('Microphone permission is required to record voice messages');
    }
    final directory = await getTemporaryDirectory();
    final fileName = 'voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(
      // Speech-friendly and small: AAC-LC, mono, 48 kbps, 22.05 kHz.
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 48000,
        sampleRate: 22050,
        numChannels: 1,
      ),
      path: '${directory.path}${Platform.pathSeparator}$fileName',
    );
    _startedAt = DateTime.now();
  }

  @override
  Future<PickedMediaModel?> stop() async {
    final startedAt = _startedAt;
    _startedAt = null;
    final path = await _recorder.stop();
    if (path == null || startedAt == null) return null;

    final file = File(path);
    final durationMs = DateTime.now().difference(startedAt).inMilliseconds;
    if (durationMs < _minDurationMs) {
      if (await file.exists()) await file.delete();
      return null;
    }
    return PickedMediaModel.fromLocalFile(
      kind: MediaKind.audio,
      path: path,
      fileName: file.uri.pathSegments.last,
      sizeBytes: await file.length(),
      mimeType: 'audio/mp4',
      durationMs: durationMs,
    );
  }

  @override
  Future<void> cancel() async {
    _startedAt = null;
    await _recorder.cancel();
  }
}
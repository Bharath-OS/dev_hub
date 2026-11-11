import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum AudioPlaybackStatus { idle, loading, playing, paused, failed }

class AudioPlaybackState extends Equatable {
  final AudioPlaybackStatus status;
  final Duration position;
  final Duration? duration;

  const AudioPlaybackState({
    this.status = AudioPlaybackStatus.idle,
    this.position = Duration.zero,
    this.duration,
  });

  bool get isPlaying => status == AudioPlaybackStatus.playing;

  AudioPlaybackState copyWith({
    AudioPlaybackStatus? status,
    Duration? position,
    Duration? duration,
  }) {
    return AudioPlaybackState(
      status: status ?? this.status,
      position: position ?? this.position,
      duration: duration ?? this.duration,
    );
  }

  @override
  List<Object?> get props => [status, position, duration];
}

/// Plays a single remote voice message.
class AudioPlaybackCubit extends Cubit<AudioPlaybackState> {
  final String url;
  final AudioPlayer _player = AudioPlayer();
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  bool _sourceLoaded = false;

  AudioPlaybackCubit({required this.url, Duration? knownDuration})
      : super(AudioPlaybackState(duration: knownDuration)) {
    _subscriptions.addAll([
      _player.onPositionChanged.listen(
        (position) => emit(state.copyWith(position: position)),
      ),
      _player.onDurationChanged.listen(
        (duration) => emit(state.copyWith(duration: duration)),
      ),
      _player.onPlayerComplete.listen(
        (_) => emit(
          state.copyWith(
            status: AudioPlaybackStatus.idle,
            position: Duration.zero,
          ),
        ),
      ),
    ]);
  }

  Future<void> togglePlayback() async {
    if (state.isPlaying) {
      await _player.pause();
      emit(state.copyWith(status: AudioPlaybackStatus.paused));
      return;
    }
    try {
      emit(state.copyWith(status: AudioPlaybackStatus.loading));
      if (_sourceLoaded && state.position > Duration.zero) {
        await _player.resume();
      } else {
        await _player.play(UrlSource(url));
        _sourceLoaded = true;
      }
      emit(state.copyWith(status: AudioPlaybackStatus.playing));
    } catch (_) {
      emit(state.copyWith(status: AudioPlaybackStatus.failed));
    }
  }

  @override
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _player.dispose();
    return super.close();
  }
}
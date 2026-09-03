import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/video.dart';
import '../services/storage_service.dart';
import '../services/youtube_audio_handler.dart';
import 'audio_providers.dart';
import 'library_provider.dart';

class PlayerController extends Notifier<PlayerState> {
  late final YoutifyAudioHandler _handler;
  Timer? _sleepTimer;

  /// Throttled progress persistence: saves to Supabase every [_progressInterval]
  /// while playing and once more when playback pauses.
  static const _progressInterval = Duration(seconds: 10);
  Timer? _progressTimer;
  String? _lastProgressVideoId;

  @override
  PlayerState build() {
    _handler = ref.watch(audioHandlerProvider);
    ref.onDispose(() {
      _sleepTimer?.cancel();
      _progressTimer?.cancel();
    });
    // Keep progress in sync with playback without spamming the DB.
    ref.listen(playbackStateProvider, (_, next) {
      final state = next.value;
      if (state != null) _onPlaybackChanged(state);
    });
    _restorePrefs();
    return const PlayerState(
      sleepingIn: null,
      speed: 1.0,
      repeat: PlayerRepeatMode.off,
      shuffle: false,
    );
  }

  void _onPlaybackChanged(PlaybackState next) {
    if (next.playing) {
      _progressTimer ??=
          Timer.periodic(_progressInterval, (_) => _saveProgress());
    } else {
      _progressTimer?.cancel();
      _progressTimer = null;
      // Flush the final position when the user pauses / track ends.
      _saveProgress(force: true);
    }
  }

  Future<void> _saveProgress({bool force = false}) async {
    final item = _handler.mediaItem.value;
    if (item is! YtMediaItem) return;
    final state = _handler.playbackState.value;
    if (!state.playing && !force) return;

    final videoId = item.video.id;
    final position = state.updatePosition.inMilliseconds / 1000.0;
    final duration = (item.duration ?? Duration.zero).inMilliseconds / 1000.0;
    // last_played is bumped only once per continuous playback session so the
    // library ordering (updated_at DESC) doesn't churn on every tick.
    final touchLastPlayed = _lastProgressVideoId != videoId;
    _lastProgressVideoId = videoId;

    try {
      await ref.read(libraryProvider.notifier).updateProgress(
            videoId: videoId,
            position: position,
            duration: duration,
            touchLastPlayed: touchLastPlayed,
          );
    } catch (_) {
      // Progress persistence is best-effort; never break playback over it.
    }
  }

  Future<void> _restorePrefs() async {
    final speed = await LocalStorageService.lastSpeed();
    final repeat = await LocalStorageService.lastRepeatMode();
    final shuffle = await LocalStorageService.shuffle();
    state = state.copyWith(
      speed: speed,
      repeat: _parseRepeat(repeat),
      shuffle: shuffle,
    );
    await _handler.setSpeed(speed);
    await _handler.setRepeat(_parseRepeat(repeat));
    await _handler.setShuffle(shuffle);
  }

  // -------------------------------------------------------- public actions

  /// Plays a single video (or starts a queue from [videos]).
  Future<void> play({
    required Video video,
    List<Video>? queue,
  }) async {
    final q = queue ?? [video];
    final mediaItems = q.map(_toMediaItem).toList(growable: false);
    // Find the starting index of [video] in the queue.
    final startIndex = q.indexWhere((v) => v.youtubeId == video.youtubeId);
    await _handler.setQueue(
      mediaItems,
      startIndex: startIndex >= 0 ? startIndex : 0,
    );
  }

  Future<void> togglePlayPause() async {
    final playing = _handler.playbackState.value.playing;
    if (playing) {
      await _handler.pause();
    } else {
      await _handler.play();
    }
  }

  Future<void> seek(Duration position) => _handler.seek(position);

  Future<void> setSpeed(double speed) async {
    state = state.copyWith(speed: speed);
    await LocalStorageService.setLastSpeed(speed);
    await _handler.setSpeed(speed);
  }

  Future<void> cycleRepeat() async {
    final next = switch (state.repeat) {
      PlayerRepeatMode.off => PlayerRepeatMode.all,
      PlayerRepeatMode.all => PlayerRepeatMode.one,
      PlayerRepeatMode.one => PlayerRepeatMode.off,
    };
    state = state.copyWith(repeat: next);
    await LocalStorageService.setLastRepeatMode(next.name);
    await _handler.setRepeat(next);
  }

  Future<void> toggleShuffle() async {
    final next = !state.shuffle;
    state = state.copyWith(shuffle: next);
    await LocalStorageService.setShuffle(next);
    await _handler.setShuffle(next);
  }

  Future<void> skipToNext() => _handler.skipToNext();
  Future<void> skipToPrevious() => _handler.skipToPrevious();

  // ----------------------------------------------------------- sleep timer

  void setSleepTimer(int? minutes) {
    _sleepTimer?.cancel();
    if (minutes == null || minutes <= 0) {
      state = state.copyWith(sleepingIn: null);
      return;
    }
    state = state.copyWith(sleepingIn: Duration(minutes: minutes));
    _sleepTimer = Timer(Duration(minutes: minutes), () async {
      await _handler.pause();
      state = state.copyWith(sleepingIn: null);
    });
  }

  void cancelSleepTimer() => setSleepTimer(null);

  // -------------------------------------------------------------- helpers

  YtMediaItem _toMediaItem(Video v) => YtMediaItem(
        id: v.youtubeId,
        title: v.title,
        artist: v.channelName,
        artUri: Uri.tryParse(v.thumbnailUrl),
        video: v,
        duration: Duration(seconds: v.durationSeconds),
      );

  PlayerRepeatMode _parseRepeat(String s) => switch (s) {
        'all' => PlayerRepeatMode.all,
        'one' => PlayerRepeatMode.one,
        _ => PlayerRepeatMode.off,
      };
}

class PlayerState {
  final Duration? sleepingIn;
  final double speed;
  final PlayerRepeatMode repeat;
  final bool shuffle;

  const PlayerState({
    required this.sleepingIn,
    required this.speed,
    required this.repeat,
    required this.shuffle,
  });

  PlayerState copyWith({
    Duration? sleepingIn,
    bool clearSleep = false,
    double? speed,
    PlayerRepeatMode? repeat,
    bool? shuffle,
  }) =>
      PlayerState(
        sleepingIn: clearSleep ? null : (sleepingIn ?? this.sleepingIn),
        speed: speed ?? this.speed,
        repeat: repeat ?? this.repeat,
        shuffle: shuffle ?? this.shuffle,
      );
}

final playerControllerProvider =
    NotifierProvider<PlayerController, PlayerState>(PlayerController.new);

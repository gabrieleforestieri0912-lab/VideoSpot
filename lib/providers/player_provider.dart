import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/video.dart';
import '../services/storage_service.dart';
import '../services/youtube_audio_handler.dart';
import 'audio_providers.dart';

class PlayerController extends Notifier<PlayerState> {
  late final YoutifyAudioHandler _handler;
  Timer? _sleepTimer;

  @override
  PlayerState build() {
    _handler = ref.watch(audioHandlerProvider);
    ref.onDispose(() {
      _sleepTimer?.cancel();
    });
    _restorePrefs();
    return const PlayerState(
      sleepingIn: null,
      speed: 1.0,
      repeat: PlayerRepeatMode.off,
      shuffle: false,
    );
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
  }

  Future<void> toggleShuffle() async {
    final next = !state.shuffle;
    state = state.copyWith(shuffle: next);
    await LocalStorageService.setShuffle(next);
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

enum PlayerRepeatMode { off, all, one }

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

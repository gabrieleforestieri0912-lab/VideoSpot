import 'dart:async';
import 'dart:math';

import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';
import 'package:rxdart/rxdart.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart' as yt;

import '../models/video.dart';

/// Repeat behaviour applied when a track ends (or when a skip goes past the
/// end of the queue).
enum PlayerRepeatMode { off, all, one }

/// A media item representing a YouTube video.
///
/// The [id] is the YouTube video id. The base audio source is decoupled:
/// the handler resolves the actual stream URL at play time, because YouTube
/// URLs expire after a few hours and we don't want stale entries in a long
/// queue.
class YtMediaItem extends MediaItem {
  const YtMediaItem({
    required super.id,
    required super.title,
    required super.artist,
    required super.artUri,
    required this.video,
    super.duration,
  });

  final Video video;
}

/// The bridge between just_audio and the system media controls. Lives for the
/// whole app lifetime, owned by Riverpod.
class VideoSpotAudioHandler extends BaseAudioHandler with SeekHandler {
  final AudioPlayer _player = AudioPlayer();
  yt.YoutubeExplode _yt = yt.YoutubeExplode();
  bool _ytDisposed = false;
  bool _recovering = false;

  /// Currently-played item index in [queue].
  int _currentIndex = -1;

  /// Playback-loop and random-order settings, driven by the UI via
  /// [setRepeat] / [setShuffle].
  PlayerRepeatMode _repeat = PlayerRepeatMode.off;
  bool _shuffle = false;
  final Random _random = Random();

  /// Mutex so concurrent skip/play/seek requests don't double-load just_audio.
  Future<void> _operation = Future.value();

  /// Stream URL cache, TTL-aware (YouTube URL TTL ≈ 6h, we evict after 5h).
  static const _cacheTtl = Duration(hours: 5);
  final Map<String, ({Uri url, DateTime fetchedAt})> _resolvedUrls = {};

  final BehaviorSubject<Duration> _position =
      BehaviorSubject.seeded(Duration.zero);
  final List<StreamSubscription<dynamic>> _subs = [];

  /// Whether the screen wakelock is currently held (only while playing).
  bool _wakelockOn = false;

  VideoSpotAudioHandler() {
    _wirePlaybackEvents();
    _wireCompletions();
    _wireDurationUpdates();
    _wirePosition();
  }

  /// Reactive current position. Updates while playing.
  Stream<Duration> get positionStream => _position.stream;

  // ---------------------------------------------------------------- wiring
  void _wirePlaybackEvents() {
    _subs.add(
      _player.playbackEventStream.listen(_broadcastState),
    );
  }

  void _wireCompletions() {
    _subs.add(_player.processingStateStream.listen((state) {
      // Direct call into the internal guard to avoid double-queuing via the
      // public skipToNext() (which itself enqueues).
      if (state == ProcessingState.completed && _currentIndex >= 0) {
        _enqueue(_handleTrackEnd);
      }
    }));
  }

  /// What to do when the current track finishes naturally.
  Future<void> _handleTrackEnd() async {
    if (_repeat == PlayerRepeatMode.one && queue.value.isNotEmpty) {
      // Replay the same track from the top.
      await _skipToQueueItemInternal(_currentIndex);
      return;
    }
    await _skipToQueueItemInternal(_currentIndex + 1);
  }

  /// Feeds the real playback position to the UI (progress bar, elapsed time).
  /// Without this the position stream would only ever change on explicit
  /// seeks and the progress bar would stay frozen at 0:00.
  void _wirePosition() {
    _subs.add(_player.positionStream.listen(_position.add));
  }

  void _wireDurationUpdates() {
    _subs.add(_player.durationStream.listen((dur) {
      if (dur == null) return;
      final m = mediaItem.value;
      // Re-emit a YtMediaItem we own — never blindly cast the result of
      // MediaItem.copyWith() (it can return a plain MediaItem losing
      // our custom [video] field).
      if (m is YtMediaItem && m.duration != dur && dur > Duration.zero) {
        mediaItem.add(YtMediaItem(
          id: m.id,
          title: m.title,
          artist: m.artist ?? '',
          artUri: m.artUri,
          video: m.video,
          duration: dur,
        ));
      }
    }));
  }

  void _broadcastState(PlaybackEvent event) {
    final playing = _player.playing;
    _syncWakelock(playing);
    playbackState.add(playbackState.value.copyWith(
      controls: [
        MediaControl.skipToPrevious,
        if (playing) MediaControl.pause else MediaControl.play,
        MediaControl.stop,
        MediaControl.skipToNext,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
      },
      androidCompactActionIndices: const [0, 1, 3],
      processingState: _mapProcessingState(_player.processingState),
      playing: playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
      // just_audio always reports 0 for a single AudioSource, so prefer our
      // own queue index (otherwise the player always says "Track 1").
      queueIndex: _currentIndex >= 0 ? _currentIndex : event.currentIndex,
    ));
  }

  /// Only keep the screen awake while audio is actually playing.
  void _syncWakelock(bool playing) {
    if (playing == _wakelockOn) return;
    _wakelockOn = playing;
    unawaited(_setWakelock(playing));
  }

  Future<void> _setWakelock(bool enabled) async {
    try {
      if (enabled) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (_) {
      // Wakelock is a nice-to-have; never let it break playback.
    }
  }

  AudioProcessingState _mapProcessingState(ProcessingState s) {
    switch (s) {
      case ProcessingState.idle:
        return AudioProcessingState.idle;
      case ProcessingState.loading:
        return AudioProcessingState.loading;
      case ProcessingState.buffering:
        return AudioProcessingState.buffering;
      case ProcessingState.ready:
        return AudioProcessingState.ready;
      case ProcessingState.completed:
        return AudioProcessingState.completed;
    }
  }

  /// Serialises every action on just_audio to one queue slot.
  Future<T> _enqueue<T>(Future<T> Function() task) {
    final completer = Completer<T>();
    final next = _operation.then((_) async {
      try {
        completer.complete(await task());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    _operation = next.catchError((_) {});
    return completer.future;
  }

  // ----------------------------------------------------------- public API

  /// Replace queue and start playing the track at [startIndex].
  Future<void> setQueue(
    List<YtMediaItem> items, {
    int startIndex = 0,
  }) =>
      _enqueue(() async {
        if (items.isEmpty) return;
        var queueItems = items;
        var start = startIndex.clamp(0, items.length - 1);
        if (_shuffle && items.length > 2) {
          // Keep the tapped track first, randomise the rest.
          final rest = [...items];
          final first = rest.removeAt(start);
          rest.shuffle(_random);
          queueItems = [first, ...rest];
          start = 0;
        }
        queue.add(queueItems);
        await _skipToQueueItemInternal(start);
      });

  /// Sets how the queue behaves when the current track ends.
  Future<void> setRepeat(PlayerRepeatMode mode) =>
      _enqueue(() async => _repeat = mode);

  /// Toggles shuffle. When enabled, the queue is reordered so the currently
  /// playing track stays first and the rest play in random order; playback
  /// keeps its place in the new order. Disabling it keeps the current order
  /// and simply stops randomising future skips.
  Future<void> setShuffle(bool enabled) => _enqueue(() async {
        if (_shuffle == enabled) return;
        _shuffle = enabled;
        if (!enabled) return;
        final q = queue.value;
        if (q.length <= 2) return;
        final currentIndex = _currentIndex;
        if (currentIndex < 0 || currentIndex >= q.length) return;
        final current = q[currentIndex];
        final rest = [...q]..removeAt(currentIndex);
        rest.shuffle(_random);
        _currentIndex = 0;
        queue.add([current, ...rest]);
        _broadcastState(_player.playbackEvent);
      });

  @override
  Future<void> play() => _enqueue(() async {
        // just_audio's play() future only completes when playback stops, so
        // awaiting it would block the action queue (and every later
        // pause/seek/skip) for the whole track.
        unawaited(_player.play());
      });

  @override
  Future<void> pause() => _enqueue(() => _player.pause());

  @override
  Future<void> stop() => _enqueue(() async {
        await _player.stop();
        _currentIndex = -1;
        // Clear the queue/media item so the mini-player and the system
        // notification disappear instead of showing a dead track.
        mediaItem.add(null);
        queue.add(const []);
        _position.add(Duration.zero);
        await super.stop();
      });

  @override
  Future<void> seek(Duration position) => _enqueue(() async {
        await _player.seek(position);
        _position.add(position);
      });

  @override
  Future<void> setSpeed(double speed) => _enqueue(() async {
        await _player.setSpeed(speed);
        _broadcastState(_player.playbackEvent);
      });

  @override
  Future<void> skipToQueueItem(int index) =>
      _enqueue(() => _skipToQueueItemInternal(index));

  Future<void> _skipToQueueItemInternal(int index) async {
    final q = queue.value;
    if (q.isEmpty) {
      _currentIndex = -1;
      mediaItem.add(null);
      await _player.stop();
      return;
    }
    // With repeat-all the queue is a loop: wrap out-of-range requests
    // (next past the end, previous before the start).
    var target = index;
    if (target < 0 || target >= q.length) {
      if (_repeat == PlayerRepeatMode.all) {
        target = ((target % q.length) + q.length) % q.length;
      } else {
        _currentIndex = -1;
        mediaItem.add(null);
        await _player.stop();
        return;
      }
    }
    _currentIndex = target;
    final item = q[target] as YtMediaItem;
    mediaItem.add(item);

    // Surface an immediate "loading" notification.
    playbackState.add(playbackState.value.copyWith(
      processingState: AudioProcessingState.loading,
      playing: false,
    ));

    try {
      final uri = await _resolveUrl(item.id);
      await _player.setAudioSource(AudioSource.uri(uri));
      // Do not await play(): its future resolves when playback ends, which
      // would keep _skipToQueueItemInternal (and the serialised action queue)
      // pending for the entire track.
      unawaited(_player.play());
    } catch (_) {
      // On any failure (expired URL, throttle, blocked region) advance to the
      // next track so the queue keeps flowing.
      if (target + 1 < q.length) {
        await _skipToQueueItemInternal(target + 1);
      } else {
        await stop();
      }
    }
  }

  @override
  Future<void> skipToNext() =>
      _enqueue(() => _skipToQueueItemInternal(_currentIndex + 1));

  @override
  Future<void> skipToPrevious() {
    // If we're >3s into the track -> restart current, else previous.
    if (_player.position > const Duration(seconds: 3)) {
      return _enqueue(() => _player.seek(Duration.zero));
    }
    return _enqueue(() => _skipToQueueItemInternal(_currentIndex - 1));
  }

  Future<Uri> _resolveUrl(String youtubeId) async {
    final cached = _resolvedUrls[youtubeId];
    if (cached != null &&
        DateTime.now().difference(cached.fetchedAt) < _cacheTtl) {
      return cached.url;
    }
    await _recoverYtIfNeeded();
    // Never leave the player stuck on "loading" if YouTube stops responding.
    final manifest = await _yt.videos.streamsClient
        .getManifest(youtubeId)
        .timeout(const Duration(seconds: 25));
    final streamInfo = manifest.audioOnly.withHighestBitrate();
    final uri = streamInfo.url;
    _resolvedUrls[youtubeId] = (url: uri, fetchedAt: DateTime.now());
    return uri;
  }

  /// Race-safe recreation of [YoutubeExplode] after a dispose() calls.
  Future<void> _recoverYtIfNeeded() async {
    if (!_ytDisposed || _recovering) return;
    _recovering = true;
    try {
      _yt = yt.YoutubeExplode();
      _ytDisposed = false;
    } finally {
      _recovering = false;
    }
  }

  String? get currentYoutubeId {
    final m = mediaItem.value;
    return m is YtMediaItem ? m.id : null;
  }

  /// Cleans up streams and disposes resources. Safe to call repeatedly.
  Future<void> dispose() async {
    _ytDisposed = true;
    try {
      _yt.close();
    } catch (_) {/* already closed */}
    _resolvedUrls.clear();
    for (final s in _subs) {
      try {
        await s.cancel();
      } catch (_) {/* already cancelled */}
    }
    _subs.clear();
    await _position.close();
    await _player.dispose();
  }
}

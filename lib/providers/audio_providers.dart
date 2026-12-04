import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/youtube_audio_handler.dart';

/// Singleton instance of [VideoSpotAudioHandler]. Provided by `main.dart`.
final audioHandlerProvider = Provider<VideoSpotAudioHandler>((ref) {
  throw UnimplementedError(
    'audioHandlerProvider must be overridden in ProviderScope.',
  );
});

/// Reactive playback state (drives UI buttons, mini player).
final playbackStateProvider = StreamProvider<PlaybackState>((ref) {
  return ref.watch(audioHandlerProvider).playbackState;
});

/// Reactive currently-playing media item (drives title, artwork, etc).
final currentMediaItemProvider = StreamProvider<MediaItem?>((ref) {
  return ref.watch(audioHandlerProvider).mediaItem;
});

/// Reactive position in the current track (drives progress bars).
final positionProvider = StreamProvider<Duration>((ref) {
  return ref.watch(audioHandlerProvider).positionStream;
});

/// Reactive queue length indicator.
final queueLengthProvider = StreamProvider<int>((ref) {
  return ref
      .watch(audioHandlerProvider)
      .queue
      .map((q) => q.length);
});

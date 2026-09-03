import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/video.dart';
import '../services/import_queue_service.dart';
import '../services/supabase_service.dart';
import '../services/youtube_service.dart';
import 'supabase_provider.dart';

/// Holds the current user's saved YouTube videos.
final libraryProvider =
    AsyncNotifierProvider<LibraryController, List<Video>>(
        LibraryController.new);

class LibraryController extends AsyncNotifier<List<Video>> {
  late final SupabaseService _supabase;
  late final YouTubeService _yt;
  final ImportQueueService _queue = ImportQueueService();

  @override
  Future<List<Video>> build() async {
    _supabase = ref.watch(supabaseServiceProvider);
    _yt = YouTubeService();
    ref.onDispose(_yt.dispose);
    return _supabase.fetchLibrary();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    try {
      final next = await _supabase.fetchLibrary();
      state = AsyncValue.data(next);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Imports a URL — either a single video or an entire channel.
  ///
  /// Network errors queue the import to retry later.
  Future<ImportResult> importUrl(String url, {bool isChannel = false}) async {
    if (isChannel) {
      final id = YouTubeService.extractChannelIdentifier(url);
      if (id == null) {
        return ImportResult.failure('Invalid channel URL');
      }
      try {
        final metas = await _yt.importFromChannel(id);
        if (metas.isEmpty) {
          // Channel handles aren’t supported in this build and YouTube
          // occasionally throttles unsigned callers — surface a real error
          // instead of pretending the URL was queued offline.
          return ImportResult.failure(
            'Channel import failed. Try a direct channel URL '
            '(youtube.com/channel/<id>) or retry later.',
          );
        }
        for (final m in metas) {
          final video = await _supabase.upsertVideo(m.toInsertRow());
          await _supabase.addToLibrary(video.id);
        }
        await refresh();
        return ImportResult.success(count: metas.length);
      } catch (_) {
        await _queue.add(PendingImport(
          url: url,
          isChannel: true,
          timestamp: DateTime.now(),
        ));
        return ImportResult.queued();
      }
    }

    final vid = YouTubeService.extractVideoId(url);
    if (vid == null) return ImportResult.failure('Invalid YouTube URL');

    try {
      final meta = await _yt.fetchVideoMetadata(vid);
      final video = await _supabase.upsertVideo(meta.toInsertRow());
      await _supabase.addToLibrary(video.id);
      await refresh();
      return ImportResult.success(count: 1);
    } catch (_) {
      await _queue.add(PendingImport(
        url: url,
        isChannel: false,
        timestamp: DateTime.now(),
      ));
      return ImportResult.queued();
    }
  }

  Future<void> toggleFavorite(String videoId) async {
    final next = await _supabase.toggleFavorite(videoId);
    final current = state.value ?? const [];
    state = AsyncValue.data([
      for (final v in current)
        if (v.id == videoId) v.copyWith(isFavorite: next) else v,
    ]);
  }

  Future<void> deleteVideo(String videoId) async {
    await _supabase.removeFromLibrary(videoId);
    final current = state.value ?? const [];
    state = AsyncValue.data(
        current.where((v) => v.id != videoId).toList(growable: false));
  }

  Future<void> updateProgress({
    required String videoId,
    required double position,
    required double duration,
    bool touchLastPlayed = false,
  }) async {
    await _supabase.updateProgress(
      videoId: videoId,
      position: position,
      duration: duration,
      touchLastPlayed: touchLastPlayed,
    );
    final current = state.value ?? const [];
    state = AsyncValue.data([
      for (final v in current)
        if (v.id == videoId)
          v.copyWith(
            progressPosition: position,
            progressDuration: duration,
            lastPlayed: touchLastPlayed ? DateTime.now() : v.lastPlayed,
            completed: position >= duration - 5 && duration > 0,
          )
        else
          v,
    ]);
  }

  /// Drains the offline queue when connectivity is back.
  Future<int> flushQueue() async {
    final pending = await _queue.all();
    if (pending.isEmpty) return 0;
    int imported = 0;
    for (final p in pending) {
      final r = await importUrl(p.url, isChannel: p.isChannel);
      if (r.success) imported++;
    }
    await _queue.clear();
    return imported;
  }
}

enum ImportStatus { success, queued, failure }

class ImportResult {
  final ImportStatus status;
  final int count;
  final String? message;
  ImportResult._(this.status, this.count, this.message);

  factory ImportResult.success({required int count}) =>
      ImportResult._(ImportStatus.success, count, null);
  factory ImportResult.queued() =>
      ImportResult._(ImportStatus.queued, 0, 'Saved for retry');
  factory ImportResult.failure(String m) =>
      ImportResult._(ImportStatus.failure, 0, m);

  bool get success => status == ImportStatus.success;
}

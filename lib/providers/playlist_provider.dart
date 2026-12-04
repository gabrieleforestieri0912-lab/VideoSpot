import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/playlist.dart';
import '../services/supabase_service.dart';
import 'auth_provider.dart';
import 'supabase_provider.dart';

final playlistsProvider =
    AsyncNotifierProvider<PlaylistsController, List<Playlist>>(
        PlaylistsController.new);

class PlaylistsController extends AsyncNotifier<List<Playlist>> {
  // Reassignable: `build()` re-runs when the user changes.
  late SupabaseService _supabase;

  @override
  Future<List<Playlist>> build() async {
    _supabase = ref.watch(supabaseServiceProvider);
    // Rebuild for the newly signed-in account instead of keeping the
    // previous user's playlists cached in memory.
    final user = await ref.watch(currentUserProvider.future);
    if (user == null) return const [];
    return _supabase.fetchPlaylists();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    try {
      final list = await _supabase.fetchPlaylists();
      state = AsyncValue.data(list);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<Playlist?> create({
    required String name,
    String description = '',
    bool isPublic = false,
  }) async {
    final created = await _supabase.createPlaylist(
      name: name,
      description: description,
      isPublic: isPublic,
    );
    final list = <Playlist>[...(state.value ?? const []), created];
    state = AsyncValue.data(list);
    return created;
  }

  Future<void> delete(String playlistId) async {
    await _supabase.deletePlaylist(playlistId);
    final list = (state.value ?? const [])
        .where((p) => p.id != playlistId)
        .toList(growable: false);
    state = AsyncValue.data(list);
  }

  Future<void> addVideo({
    required String playlistId,
    required String videoId,
  }) async {
    await _supabase.addVideoToPlaylist(
      playlistId: playlistId,
      videoId: videoId,
    );
    await refresh();
  }

  Future<void> removeVideo({
    required String playlistId,
    required String videoId,
  }) async {
    await _supabase.removeVideoFromPlaylist(
      playlistId: playlistId,
      videoId: videoId,
    );
    await refresh();
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/playlist.dart';
import '../providers/player_provider.dart';
import '../providers/playlist_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/video_tile.dart';

class PlaylistDetailScreen extends ConsumerWidget {
  const PlaylistDetailScreen({super.key, required this.playlistId});
  final String playlistId;

  Playlist? _find(List<Playlist> list) {
    for (final p in list) {
      if (p.id == playlistId) return p;
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(playlistsProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: state.when(
          data: (list) => Text(
            _find(list)?.name ?? 'Playlist',
            style: const TextStyle(color: AppColors.white),
          ),
          loading: () => const Text(
            'Loading…',
            style: TextStyle(color: AppColors.white),
          ),
          error: (_, __) => const Text(
            'Error',
            style: TextStyle(color: AppColors.white),
          ),
        ),
      ),
      body: state.when(
        loading: () => const LoadingShimmerList(),
        error: (e, _) => Center(
          child: Text('$e', style: const TextStyle(color: AppColors.errorPink)),
        ),
        data: (list) {
          final p = _find(list);
          if (p == null) {
            return const Center(
              child: Text(
                'Playlist not found.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            );
          }
          if (p.videos.isEmpty) {
            return const Center(
              child: Text(
                'No videos in this playlist yet.\nAdd some from the player.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
            itemCount: p.videos.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final v = p.videos[i];
              return VideoTile(
                video: v,
                onTap: () async {
                  await ref
                      .read(playerControllerProvider.notifier)
                      .play(video: v, queue: p.videos);
                  if (context.mounted) context.push('/player');
                },
                onLongPress: () async {
                  await ref
                      .read(playlistsProvider.notifier)
                      .removeVideo(playlistId: p.id, videoId: v.id);
                },
              );
            },
          );
        },
      ),
    );
  }
}



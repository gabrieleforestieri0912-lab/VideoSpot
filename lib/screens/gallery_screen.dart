import "dart:async";

import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:go_router/go_router.dart";

import "../models/video.dart";
import "../providers/library_provider.dart";
import "../providers/player_provider.dart";
import "../theme/app_colors.dart";
import "../widgets/gradient_button.dart";
import "../widgets/video_tile.dart";

class GalleryScreen extends ConsumerStatefulWidget {
  const GalleryScreen({super.key});

  @override
  ConsumerState<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends ConsumerState<GalleryScreen> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ref.read(libraryProvider.notifier).flushQueue();
    });
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {}

  void _play(Video video, List<Video> queue) {
    // Start loading in the background and open the player immediately.
    // Resolving the YouTube stream URL can take several seconds; blocking the
    // tap on it made the app look frozen.
    unawaited(
      ref
          .read(playerControllerProvider.notifier)
          .play(video: video, queue: queue)
          .catchError((_) {}),
    );
    context.push("/player");
  }

  @override
  Widget build(BuildContext context) {
    final libraryAsync = ref.watch(libraryProvider);

    return RefreshIndicator(
      color: AppColors.purple300,
      backgroundColor: AppColors.carbon,
      onRefresh: () => ref.read(libraryProvider.notifier).refresh(),
      child: libraryAsync.when(
        data: (videos) {
          if (videos.isEmpty) return const _EmptyState();
          return CustomScrollView(
            controller: _scroll,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                sliver: SliverToBoxAdapter(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.easeOut,
                    builder: (context, value, child) => Opacity(
                      opacity: value,
                      child: Transform.translate(
                        offset: Offset(0, 20 * (1 - value)),
                        child: child,
                      ),
                    ),
                    child: const _Header(),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.85,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 14,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, i) {
                      final v = videos[i];
                      return _AnimatedTile(
                        index: i,
                        child: VideoGridCard(
                          video: v,
                          onTap: () => _play(v, videos),
                          onLongPress: () => _showActions(context, v),
                          onFavoriteToggle: () => ref
                              .read(libraryProvider.notifier)
                              .toggleFavorite(v.id),
                        ),
                      );
                    },
                    childCount: videos.length,
                  ),
                ),
              ),
            ],
          );
        },
        loading: () => const LoadingShimmerList(),
        error: (e, _) => _ErrorState(
          message: e.toString(),
          onRetry: () => ref.read(libraryProvider.notifier).refresh(),
        ),
      ),
    );
  }

  void _showActions(BuildContext context, Video video) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.carbon,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Material(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(
                  video.title,
                  style: const TextStyle(color: AppColors.white),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  video.channelName,
                  style: const TextStyle(color: AppColors.purple200),
                ),
              ),
              const Divider(color: AppColors.border),
              ListTile(
                leading: const Icon(
                  Icons.favorite_outline,
                  color: AppColors.purple200,
                ),
                title: const Text(
                  "Toggle favorite",
                  style: TextStyle(color: AppColors.white),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  ref.read(libraryProvider.notifier).toggleFavorite(video.id);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: AppColors.errorPink,
                ),
                title: const Text(
                  "Remove from library",
                  style: TextStyle(color: AppColors.errorPink),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  ref.read(libraryProvider.notifier).deleteVideo(video.id);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimatedTile extends StatelessWidget {
  const _AnimatedTile({required this.index, required this.child});
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 400 + (index * 50).clamp(0, 600)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 30 * (1 - value)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Your library",
          style: TextStyle(
            color: AppColors.white,
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          "Tap a video to play. Background playback keeps the music going.",
          style: TextStyle(
            color: AppColors.lavenderWhite.withValues(alpha: 0.7),
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 800),
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.scale(
          scale: 0.9 + (0.1 * value),
          child: child,
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 60),
          const Center(
            child: Icon(
              Icons.library_music,
              color: AppColors.purple300,
              size: 64,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            "No videos yet",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "Paste a YouTube link or import a channel to start listening.",
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 28),
          GradientButton(
            label: "Import your first video",
            icon: Icons.input_rounded,
            onPressed: () => context.push("/import"),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 60),
        const Icon(Icons.cloud_off, color: AppColors.errorPink, size: 56),
        const SizedBox(height: 12),
        const Text(
          "Could not load library",
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.white,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 24),
        GhostButton(label: "Try again", onPressed: onRetry),
      ],
    );
  }
}

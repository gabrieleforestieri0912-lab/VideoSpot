import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/video.dart';
import '../providers/audio_providers.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../providers/playlist_provider.dart';
import '../services/youtube_audio_handler.dart';
import '../theme/app_colors.dart';
import '../theme/app_gradients.dart';
import '../widgets/gradient_background.dart';
import '../widgets/mini_player.dart';

const _speedOptions = [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];
const _sleepOptions = <int>[15, 30, 45, 60, 90, 120];

class PlayerScreen extends ConsumerWidget {
  const PlayerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemAsync = ref.watch(currentMediaItemProvider);
    final positionAsync = ref.watch(positionProvider);
    final stateAsync = ref.watch(playbackStateProvider);
    final ctrl = ref.read(playerControllerProvider.notifier);
    final ctrlState = ref.watch(playerControllerProvider);

    final item = itemAsync.value;
    final queueLength = ref.watch(queueLengthProvider).value ?? 0;
    if (item is! YtMediaItem || item.video.id.isEmpty) {
      // The gallery pushes this screen immediately after a tap, before the
      // handler has resolved the stream URL: show a spinner, not "nothing
      // playing".
      if (queueLength > 0) {
        return _LoadingPlayer(
          onClose: () =>
              context.canPop() ? context.pop() : context.go('/gallery'),
        );
      }
      return _EmptyPlayer(
        onClose: () =>
            context.canPop() ? context.pop() : context.go('/gallery'),
      );
    }

    final video = item.video;
    final position = positionAsync.value ?? Duration.zero;
    final duration = item.duration ?? Duration.zero;
    final playing = stateAsync.value?.playing ?? false;
    final queueIdx = stateAsync.value?.queueIndex ?? 0;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GradientBackground(
        gradient: AppGradients.ambient,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => context.canPop()
                          ? context.pop()
                          : context.go('/gallery'),
                      icon: const Icon(
                        Icons.keyboard_arrow_down,
                        color: AppColors.white,
                        size: 32,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => _openOptions(context, ref, video),
                      icon: const Icon(
                        Icons.more_horiz,
                        color: AppColors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.purple500.withValues(alpha: 0.55),
                            blurRadius: 40,
                            spreadRadius: -4,
                            offset: const Offset(0, 18),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (video.thumbnailUrl.isNotEmpty)
                              CachedNetworkImage(
                                imageUrl: video.thumbnailUrl,
                                fit: BoxFit.cover,
                                errorWidget: (_, __, ___) => Container(
                                  color: AppColors.purple900,
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    Icons.music_note,
                                    color: AppColors.purple300,
                                    size: 80,
                                  ),
                                ),
                              )
                            else
                              Container(color: AppColors.purple900),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    AppColors.pureBlack.withValues(alpha: 0.5),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    Text(
                      video.title,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      video.channelName,
                      style: const TextStyle(
                        color: AppColors.purple200,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: _ProgressSlider(
                  position: position,
                  duration: duration,
                  onSeek: ctrl.seek,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _fmt(position),
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      _fmt(duration),
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _Controls(
                playing: playing,
                repeat: ctrlState.repeat,
                shuffle: ctrlState.shuffle,
                onPlayPause: ctrl.togglePlayPause,
                onNext: ctrl.skipToNext,
                onPrevious: ctrl.skipToPrevious,
                onRepeat: ctrl.cycleRepeat,
                onShuffle: ctrl.toggleShuffle,
              ),
              const SizedBox(height: 12),
              _SpeedChips(
                current: ctrlState.speed,
                onSelected: ctrl.setSpeed,
              ),
              const SizedBox(height: 8),
              if (ctrlState.sleepingIn != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: _SleepBanner(
                    total: ctrlState.sleepingIn!,
                    onCancel: ctrl.cancelSleepTimer,
                  ),
                ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  'Track ${queueIdx + 1}',
                  style: TextStyle(
                    color: AppColors.lavenderWhite.withValues(alpha: 0.6),
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _fmt(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    if (h > 0) {
      return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  void _openOptions(BuildContext context, WidgetRef ref, Video video) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.carbon,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Material(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(
                  video.isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: AppColors.warning,
                ),
                title: Text(
                  video.isFavorite ? 'Remove favorite' : 'Add to favorites',
                  style: const TextStyle(color: AppColors.white),
                ),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  await ref
                      .read(libraryProvider.notifier)
                      .toggleFavorite(video.id);
                },
              ),
              ListTile(
                leading:
                    const Icon(Icons.playlist_add, color: AppColors.purple100),
                title: const Text(
                  'Add to playlist',
                  style: TextStyle(color: AppColors.white),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _openPlaylistPicker(context, ref, video);
                },
              ),
              ListTile(
                leading: const Icon(Icons.bedtime_outlined,
                    color: AppColors.purple100),
                title: const Text(
                  'Sleep timer',
                  style: TextStyle(color: AppColors.white),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _openSleepTimer(context, ref);
                },
              ),
              ListTile(
                leading:
                    const Icon(Icons.delete_outline, color: AppColors.errorPink),
                title: const Text(
                  'Remove from library',
                  style: TextStyle(color: AppColors.errorPink),
                ),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  await ref.read(libraryProvider.notifier).deleteVideo(video.id);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openPlaylistPicker(
      BuildContext context, WidgetRef ref, Video video) async {
    await ref.read(playlistsProvider.notifier).refresh();
    if (!context.mounted) return;
    final playlists = ref.read(playlistsProvider).valueOrNull ?? [];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.carbon,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Add to playlist',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            if (playlists.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'No playlists yet. Create one from the Playlists tab.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              )
            else
              for (final p in playlists)
                ListTile(
                  leading: const Icon(Icons.queue_music_outlined,
                      color: AppColors.purple200),
                  title: Text(
                    p.name,
                    style: const TextStyle(color: AppColors.white),
                  ),
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    await ref
                        .read(playlistsProvider.notifier)
                        .addVideo(playlistId: p.id, videoId: video.id);
                    if (context.mounted) {
                      FloatingBubble.show(
                        context,
                        'Added to ${p.name}',
                        Icons.check,
                      );
                    }
                  },
                ),
          ],
        ),
      ),
    );
  }

  void _openSleepTimer(BuildContext context, WidgetRef ref) {
    final ctrl = ref.read(playerControllerProvider.notifier);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.carbon,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Sleep timer',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            for (final m in _sleepOptions)
              ListTile(
                leading: const Icon(Icons.bedtime_outlined,
                    color: AppColors.purple200),
                title: Text(
                  '$m minutes',
                  style: const TextStyle(color: AppColors.white),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  ctrl.setSleepTimer(m);
                  FloatingBubble.show(
                      context, 'Sleep in $m min', Icons.bedtime);
                },
              ),
            ListTile(
              leading: const Icon(Icons.cancel, color: AppColors.errorPink),
              title: const Text(
                'Cancel timer',
                style: TextStyle(color: AppColors.errorPink),
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                ctrl.cancelSleepTimer();
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Progress bar that only seeks once, when the drag ends. Seeking on every
/// pixel of movement floods the audio handler with operations and makes
/// playback stutter.
class _ProgressSlider extends StatefulWidget {
  const _ProgressSlider({
    required this.position,
    required this.duration,
    required this.onSeek,
  });

  final Duration position;
  final Duration duration;
  final ValueChanged<Duration> onSeek;

  @override
  State<_ProgressSlider> createState() => _ProgressSliderState();
}

class _ProgressSliderState extends State<_ProgressSlider> {
  double? _dragValue;

  @override
  Widget build(BuildContext context) {
    final maxMs = widget.duration.inMilliseconds.toDouble();
    final max = maxMs > 0 ? maxMs : 1.0;
    final value = (_dragValue ?? widget.position.inMilliseconds.toDouble())
        .clamp(0.0, max);

    return PurpleSlider(
      min: 0,
      max: max,
      value: value.toDouble(),
      onChanged: (v) => setState(() => _dragValue = v),
      onChangeEnd: (v) {
        setState(() => _dragValue = null);
        widget.onSeek(Duration(milliseconds: v.toInt()));
      },
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.playing,
    required this.repeat,
    required this.shuffle,
    required this.onPlayPause,
    required this.onNext,
    required this.onPrevious,
    required this.onRepeat,
    required this.onShuffle,
  });

  final bool playing;
  final PlayerRepeatMode repeat;
  final bool shuffle;
  final VoidCallback onPlayPause;
  final VoidCallback onNext;
  final VoidCallback onPrevious;
  final VoidCallback onRepeat;
  final VoidCallback onShuffle;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        IconButton(
          tooltip: 'Shuffle',
          onPressed: onShuffle,
          icon: Icon(
            Icons.shuffle,
            color: shuffle ? AppColors.purple200 : AppColors.textMuted,
            size: 24,
          ),
        ),
        IconButton(
          tooltip: 'Previous',
          onPressed: onPrevious,
          iconSize: 32,
          icon: const Icon(
            Icons.skip_previous_rounded,
            color: AppColors.purple100,
          ),
        ),
        _CenterPlayButton(playing: playing, onTap: onPlayPause),
        IconButton(
          tooltip: 'Next',
          onPressed: onNext,
          iconSize: 32,
          icon: const Icon(
            Icons.skip_next_rounded,
            color: AppColors.purple100,
          ),
        ),
        IconButton(
          tooltip: 'Repeat',
          onPressed: onRepeat,
          icon: Icon(
            switch (repeat) {
              PlayerRepeatMode.one => Icons.repeat_one,
              _ => Icons.repeat,
            },
            color: repeat == PlayerRepeatMode.off
                ? AppColors.textMuted
                : AppColors.purple200,
            size: 24,
          ),
        ),
      ],
    );
  }
}

class _CenterPlayButton extends StatelessWidget {
  const _CenterPlayButton({required this.playing, required this.onTap});
  final bool playing;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 78,
        height: 78,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppGradients.primaryButton,
          boxShadow: [
            BoxShadow(
              color: AppColors.purple500,
              blurRadius: 30,
              spreadRadius: -4,
            ),
          ],
        ),
        child: Icon(
          playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
          color: AppColors.white,
          size: 44,
        ),
      ),
    );
  }
}

class _SpeedChips extends StatelessWidget {
  const _SpeedChips({required this.current, required this.onSelected});
  final double current;
  final ValueChanged<double> onSelected;
  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: [
        for (final s in _speedOptions)
          ChoiceChip(
            label: Text('${s}x'),
            selected: current == s,
            onSelected: (_) => onSelected(s),
            backgroundColor: AppColors.carbonLight,
            selectedColor: AppColors.purple500,
            labelStyle: TextStyle(
              color: current == s ? AppColors.white : AppColors.purple200,
              fontWeight: current == s ? FontWeight.w700 : FontWeight.w500,
            ),
            side: BorderSide(
              color: current == s ? AppColors.purple300 : AppColors.border,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
      ],
    );
  }
}

class _SleepBanner extends StatelessWidget {
  const _SleepBanner({required this.total, required this.onCancel});
  final Duration total;
  final VoidCallback onCancel;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.purple800.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.purple400.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.bedtime, color: AppColors.purple100),
          const SizedBox(width: 8),
          Text(
            'Sleep in ${total.inMinutes} min',
            style: const TextStyle(
              color: AppColors.purple100,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: onCancel,
            child: const Text(
              'Cancel',
              style: TextStyle(
                color: AppColors.errorPink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown while the audio handler is still resolving the stream URL.
class _LoadingPlayer extends StatelessWidget {
  const _LoadingPlayer({required this.onClose});
  final VoidCallback onClose;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pureBlack,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: AppColors.white),
          onPressed: onClose,
        ),
      ),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 46,
              height: 46,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: AppColors.purple300,
              ),
            ),
            SizedBox(height: 16),
            Text(
              'Loading audio…',
              style: TextStyle(
                color: AppColors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyPlayer extends StatelessWidget {
  const _EmptyPlayer({required this.onClose});
  final VoidCallback onClose;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pureBlack,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: AppColors.white),
          onPressed: onClose,
        ),
      ),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.music_off_outlined,
              color: AppColors.purple200,
              size: 80,
            ),
            SizedBox(height: 12),
            Text(
              'Nothing playing yet',
              style: TextStyle(
                color: AppColors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Pick a video from your library to start.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

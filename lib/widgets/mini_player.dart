import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/audio_providers.dart';
import '../providers/player_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_gradients.dart';

/// Persistent mini-player sitting above the bottom navigation. Tapping the body
/// opens the full [PlayerScreen]; tapping play/pause toggles playback.
class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key, required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemAsync = ref.watch(currentMediaItemProvider);
    final stateAsync = ref.watch(playbackStateProvider);
    final controller = ref.read(playerControllerProvider.notifier);

    final item = itemAsync.value;
    if (item == null) return const SizedBox.shrink();

    final playing = stateAsync.value?.playing ?? false;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        child: Container(
          height: 64,
          margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          decoration: BoxDecoration(
            gradient: AppGradients.cardLift,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.purple700, width: 0.8),
            boxShadow: [
              BoxShadow(
                color: AppColors.purple700.withValues(alpha: 0.4),
                blurRadius: 18,
                spreadRadius: -4,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(14),
                ),
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: item.artUri != null
                      ? CachedNetworkImage(
                          imageUrl: item.artUri.toString(),
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => Container(
                            color: AppColors.purple900,
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.music_note,
                              color: AppColors.purple300,
                            ),
                          ),
                        )
                      : Container(
                          color: AppColors.purple900,
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.music_note,
                            color: AppColors.purple300,
                          ),
                        ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        item.artist ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.purple200,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                onPressed: () => controller.skipToPrevious(),
                icon: const Icon(
                  Icons.skip_previous,
                  color: AppColors.purple100,
                ),
              ),
              IconButton(
                onPressed: controller.togglePlayPause,
                icon: Icon(
                  playing
                      ? Icons.pause_circle_filled
                      : Icons.play_circle_filled,
                  color: AppColors.white,
                  size: 38,
                ),
              ),
              IconButton(
                onPressed: () => controller.skipToNext(),
                icon: const Icon(
                  Icons.skip_next,
                  color: AppColors.purple100,
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}

/// Reusable horizontal slider whose styling matches our black+violet theme.
class PurpleSlider extends StatelessWidget {
  const PurpleSlider({
    super.key,
    required this.min,
    required this.max,
    required this.value,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final double min;
  final double max;
  final double value;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;

  @override
  Widget build(BuildContext context) {
    return SliderTheme(
      data: SliderThemeData(
        activeTrackColor: AppColors.purple300,
        inactiveTrackColor: AppColors.purple800,
        thumbColor: AppColors.purple100,
        overlayColor: AppColors.purple500.withValues(alpha: 0.25),
        trackHeight: 3,
      ),
      child: Slider(
        min: min,
        max: max,
        value: value.clamp(min, max).toDouble(),
        onChanged: onChanged,
        onChangeEnd: onChangeEnd,
      ),
    );
  }
}

/// Small floating pill "SnackbarBar" used for transient success messages.
class FloatingBubble extends StatelessWidget {
  const FloatingBubble({
    super.key,
    required this.icon,
    required this.label,
  });
  final IconData icon;
  final String label;

  static void show(BuildContext context, String label, IconData icon) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        content: FloatingBubble(icon: icon, label: label),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: AppGradients.primaryButton,
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(
            color: AppColors.purple700,
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.white, size: 18),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Lightweight bullet row used inside feature lists (premium upgrade, etc.)
class BulletRow extends StatelessWidget {
  const BulletRow(this.label, {super.key, this.icon = Icons.check});
  final String label;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, color: AppColors.purple300, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.lavenderWhite,
                fontSize: 14.5,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

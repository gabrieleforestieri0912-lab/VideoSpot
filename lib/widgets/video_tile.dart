import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../models/video.dart';
import '../theme/app_colors.dart';

/// A horizontal video row used inside gallery / search / playlists screens.
class VideoTile extends StatelessWidget {
  const VideoTile({
    super.key,
    required this.video,
    required this.onTap,
    this.onFavoriteToggle,
    this.onLongPress,
    this.showChannel = true,
  });

  final Video video;
  final VoidCallback onTap;
  final VoidCallback? onFavoriteToggle;
  final VoidCallback? onLongPress;
  final bool showChannel;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.carbon,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border, width: 0.8),
          ),
          child: Row(
            children: [
              _Thumbnail(video: video),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      video.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                      ),
                    ),
                    if (showChannel) ...[
                      const SizedBox(height: 4),
                      Text(
                        video.channelName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.purple200,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                    Row(
                      children: [
                        if (video.durationSeconds > 0) ...[
                          const Icon(
                            Icons.schedule_outlined,
                            size: 13,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            video.formattedDuration,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        if (video.progressPosition > 0 &&
                            video.progressDuration > 0) ...[
                          const Icon(
                            Icons.play_circle_outline,
                            size: 13,
                            color: AppColors.purple300,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _progressLabel(video),
                            style: const TextStyle(
                              color: AppColors.purple300,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              if (onFavoriteToggle != null)
                IconButton(
                  onPressed: onFavoriteToggle,
                  icon: Icon(
                    video.isFavorite
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color: video.isFavorite
                        ? AppColors.warning
                        : AppColors.purple300,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static String _progressLabel(Video v) {
    if (v.completed) return 'Played';
    final pct =
        ((v.progressPosition / v.progressDuration) * 100).clamp(0, 100).toInt();
    return '$pct% played';
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.video});
  final Video video;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 116,
        height: 70,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (video.thumbnailUrl.isNotEmpty)
              CachedNetworkImage(
                imageUrl: video.thumbnailUrl,
                fit: BoxFit.cover,
                placeholder: (_, __) => _shimmerBox(),
                errorWidget: (_, __, ___) => Container(
                  color: AppColors.purple900,
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.music_note,
                    color: AppColors.purple300,
                  ),
                ),
              )
            else
              _shimmerBox(),
            if (video.durationSeconds > 0)
              Positioned(
                right: 6,
                bottom: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.pureBlack.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    video.formattedDuration,
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _shimmerBox() => Shimmer.fromColors(
        baseColor: AppColors.carbon,
        highlightColor: AppColors.purple800,
        child: Container(color: AppColors.carbon),
      );
}

/// Vertical video card used inside grids ("For You" style).
class VideoGridCard extends StatelessWidget {
  const VideoGridCard({
    super.key,
    required this.video,
    required this.onTap,
    this.onFavoriteToggle,
    this.onLongPress,
  });

  final Video video;
  final VoidCallback onTap;
  final VoidCallback? onFavoriteToggle;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.carbon,
            border: Border.all(color: AppColors.border, width: 0.5),
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.all(6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (video.thumbnailUrl.isNotEmpty)
                        CachedNetworkImage(
                          imageUrl: video.thumbnailUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            color: AppColors.carbonLight,
                          ),
                          errorWidget: (_, __, ___) => Container(
                            color: AppColors.purple900,
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.music_note,
                              color: AppColors.purple300,
                            ),
                          ),
                        )
                      else
                        Container(color: AppColors.carbonLight),
                      if (video.durationSeconds > 0)
                        Positioned(
                          right: 8,
                          bottom: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.pureBlack
                                  .withValues(alpha: 0.8),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              video.formattedDuration,
                              style: const TextStyle(
                                color: AppColors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      if (onFavoriteToggle != null)
                        Positioned(
                          top: 4,
                          right: 4,
                          child: Material(
                            color: AppColors.pureBlack.withValues(alpha: 0.5),
                            shape: const CircleBorder(),
                            child: IconButton(
                              iconSize: 18,
                              padding: const EdgeInsets.all(6),
                              constraints: const BoxConstraints(),
                              onPressed: onFavoriteToggle,
                              icon: Icon(
                                video.isFavorite
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                color: video.isFavorite
                                    ? AppColors.warning
                                    : AppColors.purple100,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                video.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                video.channelName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.purple200,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Inline placeholder skeleton while async data loads.
class LoadingShimmerList extends StatelessWidget {
  const LoadingShimmerList({super.key, this.itemCount = 6});
  final int itemCount;
  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: itemCount,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, __) => Shimmer.fromColors(
        baseColor: AppColors.carbon,
        highlightColor: AppColors.purple800,
        child: Container(
          height: 90,
          decoration: BoxDecoration(
            color: AppColors.carbon,
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}

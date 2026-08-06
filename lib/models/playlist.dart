import 'video.dart';

class Playlist {
  final String id;
  final String userId;
  final String name;
  final String description;
  final bool isPublic;
  final String? thumbnail;
  final List<Video> videos;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Playlist({
    required this.id,
    required this.userId,
    required this.name,
    required this.videos,
    required this.createdAt,
    required this.updatedAt,
    this.description = '',
    this.isPublic = false,
    this.thumbnail,
  });

  factory Playlist.fromRow(Map<String, dynamic> row) {
    final rawPv = (row['playlist_videos'] as List?) ?? const [];
    final positionByVideoId = <String, int>{};
    final videos = <Video>[];
    for (final p in rawPv) {
      final m = p as Map<String, dynamic>;
      positionByVideoId[m['video_id'] as String] =
          (m['position'] as num?)?.toInt() ?? 0;
      final v = m['videos'] as Map<String, dynamic>?;
      if (v == null) continue;
      videos.add(
        Video(
          id: v['id'] as String,
          youtubeId: v['youtube_id'] as String,
          title: v['title'] as String,
          channelName: v['channel_name'] as String,
          thumbnailUrl: v['thumbnail_url'] as String? ?? '',
          durationSeconds: (v['duration'] as num?)?.toInt() ?? 0,
        ),
      );
    }
    // O(n log n) sort using the precomputed position map.
    videos.sort((a, b) {
      final pa = positionByVideoId[a.id] ?? 0;
      final pb = positionByVideoId[b.id] ?? 0;
      return pa.compareTo(pb);
    });
    return Playlist(
      id: row['id'] as String,
      userId: row['user_id'] as String,
      name: row['name'] as String? ?? 'Playlist',
      description: (row['description'] as String?) ?? '',
      isPublic: row['is_public'] == true,
      thumbnail: row['thumbnail'] as String?,
      videos: videos,
      createdAt: DateTime.parse(row['created_at'] as String),
      updatedAt: DateTime.parse(row['updated_at'] as String),
    );
  }
}

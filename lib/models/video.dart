/// A YouTube video the user has saved into their library, with per-user
/// fields (progress, favourites, etc.) baked in.
class Video {
  final String id; // UUID of the `videos` row
  final String youtubeId;
  final String title;
  final String channelName;
  final String? channelId;
  final String thumbnailUrl;
  final int durationSeconds;
  final String description;

  // Per-user fields (default from user_videos row)
  final double progressPosition;
  final double progressDuration;
  final DateTime? lastPlayed;
  final bool completed;
  final int playCount;
  final double totalWatchTime;
  final bool isFavorite;
  final bool watchLater;

  const Video({
    required this.id,
    required this.youtubeId,
    required this.title,
    required this.channelName,
    required this.thumbnailUrl,
    required this.durationSeconds,
    this.channelId,
    this.description = '',
    this.progressPosition = 0,
    this.progressDuration = 0,
    this.lastPlayed,
    this.completed = false,
    this.playCount = 0,
    this.totalWatchTime = 0,
    this.isFavorite = false,
    this.watchLater = false,
  });

  String get formattedDuration {
    final d = durationSeconds;
    if (d <= 0) return 'LIVE';
    final h = d ~/ 3600;
    final m = (d % 3600) ~/ 60;
    final s = d % 60;
    final mm = m.toString().padLeft(h > 0 ? 2 : 1, '0');
    final ss = s.toString().padLeft(2, '0');
    return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
  }

  factory Video.fromUserVideosRow(Map<String, dynamic> row) {
    final v = row['videos'] as Map<String, dynamic>;
    return Video(
      id: v['id'] as String,
      youtubeId: v['youtube_id'] as String,
      title: v['title'] as String,
      channelName: v['channel_name'] as String,
      channelId: v['channel_id'] as String?,
      thumbnailUrl: v['thumbnail_url'] as String? ?? '',
      durationSeconds: (v['duration'] as num?)?.toInt() ?? 0,
      description: (v['description'] as String?) ?? '',
      progressPosition: (row['progress_position'] as num?)?.toDouble() ?? 0,
      progressDuration: (row['progress_duration'] as num?)?.toDouble() ?? 0,
      lastPlayed: row['last_played'] != null
          ? DateTime.tryParse(row['last_played'] as String)
          : null,
      completed: row['completed'] == true,
      playCount: (row['play_count'] as num?)?.toInt() ?? 0,
      totalWatchTime: (row['total_watch_time'] as num?)?.toDouble() ?? 0,
      isFavorite: row['is_favorite'] == true,
      watchLater: row['watch_later'] == true,
    );
  }

  /// Used when we only know the core YouTube metadata (search results, etc.)
  factory Video.fromCoreRow(Map<String, dynamic> row) => Video(
        id: row['id'] as String,
        youtubeId: row['youtube_id'] as String,
        title: row['title'] as String,
        channelName: row['channel_name'] as String,
        channelId: row['channel_id'] as String?,
        thumbnailUrl: row['thumbnail_url'] as String? ?? '',
        durationSeconds: (row['duration'] as num?)?.toInt() ?? 0,
        description: (row['description'] as String?) ?? '',
      );

  Video copyWith({
    double? progressPosition,
    double? progressDuration,
    DateTime? lastPlayed,
    bool? completed,
    int? playCount,
    double? totalWatchTime,
    bool? isFavorite,
    bool? watchLater,
  }) =>
      Video(
        id: id,
        youtubeId: youtubeId,
        title: title,
        channelName: channelName,
        channelId: channelId,
        thumbnailUrl: thumbnailUrl,
        durationSeconds: durationSeconds,
        description: description,
        progressPosition: progressPosition ?? this.progressPosition,
        progressDuration: progressDuration ?? this.progressDuration,
        lastPlayed: lastPlayed ?? this.lastPlayed,
        completed: completed ?? this.completed,
        playCount: playCount ?? this.playCount,
        totalWatchTime: totalWatchTime ?? this.totalWatchTime,
        isFavorite: isFavorite ?? this.isFavorite,
        watchLater: watchLater ?? this.watchLater,
      );

  /// Converts a list of JSON maps to a list of [Video] objects.
  static List<Video> fromJsonList(List<dynamic> jsonList) {
    return jsonList.map((json) => Video.fromJson(json)).toList();
  }

  /// Converts a JSON map to a [Video] object.
  factory Video.fromJson(Map<String, dynamic> json) => Video(
    id: json['id'] as String,
    youtubeId: json['youtubeId'] as String,
    title: json['title'] as String,
    channelName: json['channelName'] as String,
    channelId: json['channelId'] as String?,
    thumbnailUrl: json['thumbnailUrl'] as String? ?? '',
    durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
    description: json['description'] as String? ?? '',
    progressPosition: (json['progressPosition'] as num?)?.toDouble() ?? 0,
    progressDuration: (json['progressDuration'] as num?)?.toDouble() ?? 0,
    lastPlayed: json['lastPlayed'] != null
        ? DateTime.tryParse(json['lastPlayed'] as String)
        : null,
    completed: json['completed'] == true,
    playCount: (json['playCount'] as num?)?.toInt() ?? 0,
    totalWatchTime: (json['totalWatchTime'] as num?)?.toDouble() ?? 0,
    isFavorite: json['isFavorite'] == true,
    watchLater: json['watchLater'] == true,
  );

  /// Converts a [Video] object to a JSON map.
  Map<String, dynamic> toJson() => {
        'id': id,
        'youtubeId': youtubeId,
        'title': title,
        'channelName': channelName,
        'channelId': channelId,
        'thumbnailUrl': thumbnailUrl,
        'durationSeconds': durationSeconds,
        'description': description,
        'progressPosition': progressPosition,
        'progressDuration': progressDuration,
        'lastPlayed': lastPlayed?.toIso8601String(),
        'completed': completed,
        'playCount': playCount,
        'totalWatchTime': totalWatchTime,
        'isFavorite': isFavorite,
        'watchLater': watchLater,
      };
}

/// An entry queued for offline replay when network was unavailable.
class PendingImport {
  final String url;
  final bool isChannel;
  final DateTime timestamp;

  const PendingImport({
    required this.url,
    required this.isChannel,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'url': url,
        'isChannel': isChannel,
        'timestamp': timestamp.millisecondsSinceEpoch,
      };

  factory PendingImport.fromJson(Map<String, dynamic> json) => PendingImport(
        url: json['url'] as String,
        isChannel: json['isChannel'] as bool? ?? false,
        timestamp: DateTime.fromMillisecondsSinceEpoch(
          (json['timestamp'] as num?)?.toInt() ?? 0,
        ),
      );
}

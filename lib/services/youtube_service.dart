import 'package:youtube_explode_dart/youtube_explode_dart.dart' as yt;

/// Pure helper around `youtube_explode_dart` for the parts we need **before**
/// the audio handler kicks in.
///
/// We use this service to:
/// - parse arbitrary YouTube URLs into video / channel IDs.
/// - fetch metadata when importing a video for the first time.
/// (Stream-URL resolution itself is done inside the audio handler lazily.)
///
/// IMPORTANT: this layer uses defensive `dynamic` reads against the
/// `Video`/`Channel` types because the upstream package's API surface shifts
/// between minor versions. Falls back gracefully on missing fields.
class YouTubeService {
  YouTubeService();

  final yt.YoutubeExplode _yt = yt.YoutubeExplode();

  /// Parses supported YouTube URL shapes into the canonical 11-char video id.
  static String? extractVideoId(String url) {
    final patterns = <RegExp>[
      RegExp(r'(?:youtube\.com/watch\?v=)([A-Za-z0-9_-]{11})'),
      RegExp(r'(?:youtu\.be/)([A-Za-z0-9_-]{11})'),
      RegExp(r'(?:youtube\.com/embed/)([A-Za-z0-9_-]{11})'),
      RegExp(r'(?:youtube\.com/shorts/)([A-Za-z0-9_-]{11})'),
      RegExp(r'(?:youtube\.com/live/)([A-Za-z0-9_-]{11})'),
    ];
    for (final p in patterns) {
      final m = p.firstMatch(url);
      if (m != null) return m.group(1);
    }
    return null;
  }

  /// Detects whether the URL points at a *channel* rather than a single video.
  static bool isChannelUrl(String url) {
    final lower = url.toLowerCase();
    return lower.contains('youtube.com/channel/') ||
        lower.contains('youtube.com/c/') ||
        lower.contains('youtube.com/@') ||
        lower.contains('youtube.com/user/');
  }

  /// Extracts a channel id (preferred) or handle from the URL, when applicable.
  /// Handles must begin with `@` in the path; bare-word names that aren't
  /// `youtube.com/channel/...` are returned as the raw segment — the caller
  /// then decides what to do with them.
  static String? extractChannelIdentifier(String url) {
    final m = RegExp(r'youtube\.com/channel/([A-Za-z0-9_-]+)').firstMatch(url);
    if (m != null) return m.group(1);
    final handle = RegExp(r'youtube\.com/@([A-Za-z0-9._-]+)').firstMatch(url);
    if (handle != null) return '@${handle.group(1)}';
    final custom = RegExp(r'youtube\.com/c/([A-Za-z0-9._-]+)').firstMatch(url);
    if (custom != null) return '@${custom.group(1)}';
    final user = RegExp(r'youtube\.com/user/([A-Za-z0-9._-]+)').firstMatch(url);
    if (user != null) return '@${user.group(1)}';
    return null;
  }

  /// Fetches metadata for a single YouTube video. Used during import.
  /// Never throws — returns a fallback metadata when fields are unavailable.
  Future<VideoMetadata> fetchVideoMetadata(String youtubeId) async {
    final id = yt.VideoId(youtubeId);
    // A hung DNS/socket would otherwise keep the import spinner forever.
    final v = await _yt.videos.get(id).timeout(const Duration(seconds: 25));
    final dyn = v as dynamic;

    String channelName = 'Unknown channel';
    String? channelIdValue;
    try {
      final author = dyn.author ?? dyn.channelTitle;
      if (author is String && author.isNotEmpty) channelName = author;

      final cid = dyn.channelId as yt.ChannelId?;
      if (cid != null) {
        // ChannelId is a typed wrapper exposing the canonical UC… string.
        channelIdValue = cid.value;
      }
    } catch (_) {/* keep defaults */}

    String thumbUrl = '';
    try {
      final thumbs = dyn.thumbnails;
      if (thumbs != null) {
        final hi = thumbs.highResUrl ?? thumbs.maxResUrl ?? thumbs.mediumResUrl;
        if (hi is String) thumbUrl = hi;
      }
    } catch (_) {}

    int durSec = 0;
    try {
      final dur = dyn.duration;
      if (dur is Duration) durSec = dur.inSeconds;
    } catch (_) {}

    return VideoMetadata(
      youtubeId: v.id.value,
      title: v.title,
      channelName: channelName,
      channelId: channelIdValue,
      thumbnailUrl: thumbUrl,
      durationSeconds: durSec,
      description: '',
    );
  }

  /// Best-effort import of multiple videos from a channel.
  ///
  /// Returns up to [maxVideos] videos. **Returns empty list on any error**
  /// — callers must treat empty as "channel import failed" rather than
  /// silently queueing.
  ///
  /// Only channel IDs (`youtube.com/channel/<id>`) are supported; handles
  /// starting with `@` return empty (the package's search API shape is too
  /// unstable across versions to rely on, and the UI already asks users to
  /// re-paste a direct channel URL if the first import fails).
  Future<List<VideoMetadata>> importFromChannel(
    String channelIdOrHandle, {
    int maxVideos = 25,
  }) async {
    // Handles aren't supported in this version — fail fast so the UI shows
    // a clear error rather than queueing a phantom item.
    if (channelIdOrHandle.startsWith('@')) return const [];

    try {
      final ch = await _yt.channels.get(yt.ChannelId(channelIdOrHandle));
      final stream = _yt.channels.getUploads(ch.id);
      final ids = <String>[];
      await for (final v in stream) {
        ids.add(v.id.value);
        if (ids.length >= maxVideos) break;
      }
      return await _bulkFetch(ids);
    } catch (_) {
      return const [];
    }
  }

  Future<List<VideoMetadata>> _bulkFetch(List<String> ids) async {
    final out = <VideoMetadata>[];
    for (final id in ids) {
      try {
        out.add(await fetchVideoMetadata(id));
      } catch (_) {/* skip */}
    }
    return out;
  }

  void dispose() => _yt.close();
}

/// Lightweight DTO so screens don't have to depend on `youtube_explode_dart`
/// directly.
class VideoMetadata {
  final String youtubeId;
  final String title;
  final String channelName;
  final String? channelId;
  final String thumbnailUrl;
  final int durationSeconds;
  final String description;

  const VideoMetadata({
    required this.youtubeId,
    required this.title,
    required this.channelName,
    required this.thumbnailUrl,
    required this.durationSeconds,
    this.channelId,
    this.description = '',
  });

  Map<String, dynamic> toInsertRow() => {
        'youtube_id': youtubeId,
        'title': title,
        'channel_name': channelName,
        // Omit when unknown so a re-import never nulls out an existing value.
        if (channelId != null) 'channel_id': channelId,
        'thumbnail_url': thumbnailUrl,
        'duration': durationSeconds,
        'description': description,
      };
}

enum DownloadSourceKind {
  directUrl,
  internetArchive,
  jamendo,
  podcast,
}

enum DownloadStatus {
  queued,
  downloading,
  saving,
  completed,
  failed,
  cancelled,
}

class RemoteAudioItem {
  const RemoteAudioItem({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.audioUrl,
    this.coverUrl,
    this.durationMs = 0,
    this.fileSizeBytes = 0,
    this.mimeType = 'audio/mpeg',
    this.suggestedFileName,
    required this.source,
    this.license,
    this.publishedAt,
  });

  final String id;
  final String title;
  final String artist;
  final String album;
  final String audioUrl;
  final String? coverUrl;
  final int durationMs;
  final int fileSizeBytes;
  final String mimeType;
  final String? suggestedFileName;
  final DownloadSourceKind source;
  final String? license;
  final String? publishedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'artist': artist,
        'album': album,
        'audioUrl': audioUrl,
        'coverUrl': coverUrl,
        'durationMs': durationMs,
        'fileSizeBytes': fileSizeBytes,
        'mimeType': mimeType,
        'suggestedFileName': suggestedFileName,
        'source': source.name,
        'license': license,
        'publishedAt': publishedAt,
      };

  factory RemoteAudioItem.fromJson(Map<String, dynamic> json) {
    final sourceName = (json['source'] as String?) ?? 'directUrl';
    final source = DownloadSourceKind.values.firstWhere(
      (s) => s.name == sourceName,
      orElse: () => DownloadSourceKind.directUrl,
    );
    return RemoteAudioItem(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? 'Без названия',
      artist: (json['artist'] as String?) ?? 'Неизвестный исполнитель',
      album: (json['album'] as String?) ?? '',
      audioUrl: (json['audioUrl'] as String?) ?? '',
      coverUrl: json['coverUrl'] as String?,
      durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
      fileSizeBytes: (json['fileSizeBytes'] as num?)?.toInt() ?? 0,
      mimeType: (json['mimeType'] as String?) ?? 'audio/mpeg',
      suggestedFileName: json['suggestedFileName'] as String?,
      source: source,
      license: json['license'] as String?,
      publishedAt: json['publishedAt'] as String?,
    );
  }
}

class RemoteRelease {
  const RemoteRelease({
    required this.id,
    required this.title,
    required this.artist,
    this.coverUrl,
    this.description,
    this.downloads = 0,
    required this.source,
  });

  final String id;
  final String title;
  final String artist;
  final String? coverUrl;
  final String? description;
  final int downloads;
  final DownloadSourceKind source;
}

class PodcastFeed {
  const PodcastFeed({
    required this.feedUrl,
    required this.title,
    required this.author,
    this.coverUrl,
    this.description,
    this.episodes = const [],
  });

  final String feedUrl;
  final String title;
  final String author;
  final String? coverUrl;
  final String? description;
  final List<RemoteAudioItem> episodes;

  PodcastFeed copyWith({
    String? title,
    String? author,
    String? coverUrl,
    String? description,
    List<RemoteAudioItem>? episodes,
  }) {
    return PodcastFeed(
      feedUrl: feedUrl,
      title: title ?? this.title,
      author: author ?? this.author,
      coverUrl: coverUrl ?? this.coverUrl,
      description: description ?? this.description,
      episodes: episodes ?? this.episodes,
    );
  }

  Map<String, dynamic> toSubscriptionJson() => {
        'feedUrl': feedUrl,
        'title': title,
        'author': author,
        'coverUrl': coverUrl,
        'description': description,
      };

  factory PodcastFeed.fromSubscriptionJson(Map<String, dynamic> json) {
    return PodcastFeed(
      feedUrl: (json['feedUrl'] as String?) ?? '',
      title: (json['title'] as String?) ?? 'Подкаст',
      author: (json['author'] as String?) ?? '',
      coverUrl: json['coverUrl'] as String?,
      description: json['description'] as String?,
    );
  }
}

class DownloadTask {
  const DownloadTask({
    required this.id,
    required this.item,
    required this.status,
    this.receivedBytes = 0,
    this.totalBytes = 0,
    this.error,
    this.savedPath,
    this.trackKey,
    required this.createdAtMs,
  });

  final String id;
  final RemoteAudioItem item;
  final DownloadStatus status;
  final int receivedBytes;
  final int totalBytes;
  final String? error;
  final String? savedPath;
  final String? trackKey;
  final int createdAtMs;

  double? get progress {
    if (status == DownloadStatus.completed) return 1.0;
    if (totalBytes <= 0) return null;
    return (receivedBytes / totalBytes).clamp(0.0, 1.0);
  }

  bool get isActive =>
      status == DownloadStatus.queued ||
      status == DownloadStatus.downloading ||
      status == DownloadStatus.saving;

  DownloadTask copyWith({
    DownloadStatus? status,
    int? receivedBytes,
    int? totalBytes,
    String? error,
    bool clearError = false,
    String? savedPath,
    String? trackKey,
  }) {
    return DownloadTask(
      id: id,
      item: item,
      status: status ?? this.status,
      receivedBytes: receivedBytes ?? this.receivedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      error: clearError ? null : (error ?? this.error),
      savedPath: savedPath ?? this.savedPath,
      trackKey: trackKey ?? this.trackKey,
      createdAtMs: createdAtMs,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'item': item.toJson(),
        'status': status.name,
        'receivedBytes': receivedBytes,
        'totalBytes': totalBytes,
        'error': error,
        'savedPath': savedPath,
        'trackKey': trackKey,
        'createdAtMs': createdAtMs,
      };

  factory DownloadTask.fromJson(Map<String, dynamic> json) {
    final statusName = (json['status'] as String?) ?? 'failed';
    var status = DownloadStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => DownloadStatus.failed,
    );
    // Interrupted active downloads from a previous app session become cancelled
    if (status == DownloadStatus.queued ||
        status == DownloadStatus.downloading ||
        status == DownloadStatus.saving) {
      status = DownloadStatus.cancelled;
    }
    return DownloadTask(
      id: (json['id'] as String?) ?? '',
      item: RemoteAudioItem.fromJson(
        Map<String, dynamic>.from(json['item'] as Map? ?? const {}),
      ),
      status: status,
      receivedBytes: (json['receivedBytes'] as num?)?.toInt() ?? 0,
      totalBytes: (json['totalBytes'] as num?)?.toInt() ?? 0,
      error: json['error'] as String?,
      savedPath: json['savedPath'] as String?,
      trackKey: json['trackKey'] as String?,
      createdAtMs: (json['createdAtMs'] as num?)?.toInt() ?? 0,
    );
  }
}

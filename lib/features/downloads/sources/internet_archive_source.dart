import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/download_models.dart';
import 'direct_url_source.dart';

enum ArchiveCategory {
  allMusic('Вся музыка', 'mediatype:(audio) AND (collection:(audio_music) OR collection:(netlabels) OR collection:(opensource_audio))'),
  netlabels('Netlabels', 'mediatype:(audio) AND collection:(netlabels)'),
  classical('Классика', 'mediatype:(audio) AND (subject:(classical) OR collection:(musopen))'),
  liveConcerts('Живые записи', 'mediatype:(audio) AND collection:(etree)');

  const ArchiveCategory(this.label, this.baseQuery);
  final String label;
  final String baseQuery;
}

class InternetArchiveSource {
  static const _headers = {
    'User-Agent': DirectUrlSource.userAgent,
    'Accept': 'application/json',
  };

  static Future<List<RemoteRelease>> search(
    String query, {
    ArchiveCategory category = ArchiveCategory.allMusic,
    int limit = 24,
    http.Client? client,
  }) async {
    final trimmed = query.trim();
    final safeQuery = trimmed.replaceAll(RegExp(r'["()]+'), ' ').trim();
    final q = safeQuery.isEmpty
        ? category.baseQuery
        : '($safeQuery) AND ${category.baseQuery}';

    final uri = Uri.https('archive.org', '/advancedsearch.php', {
      'q': q,
      'fl[]': ['identifier', 'title', 'creator', 'downloads', 'description'],
      'sort[]': 'downloads desc',
      'rows': '$limit',
      'page': '1',
      'output': 'json',
    });

    final ownClient = client == null;
    final c = client ?? http.Client();
    try {
      final res =
          await c.get(uri, headers: _headers).timeout(const Duration(seconds: 18));
      if (res.statusCode != 200) {
        throw Exception('Internet Archive вернул HTTP ${res.statusCode}');
      }
      final body = jsonDecode(utf8.decode(res.bodyBytes));
      return parseSearchResponse(body);
    } finally {
      if (ownClient) c.close();
    }
  }

  static List<RemoteRelease> parseSearchResponse(dynamic decoded) {
    if (decoded is! Map<String, dynamic>) return const [];
    final response = decoded['response'];
    if (response is! Map<String, dynamic>) return const [];
    final docs = response['docs'];
    if (docs is! List) return const [];

    final out = <RemoteRelease>[];
    for (final raw in docs) {
      if (raw is! Map) continue;
      final id = (raw['identifier'] ?? '').toString().trim();
      if (id.isEmpty) continue;
      final title = _firstString(raw['title']) ?? id;
      final artist = _firstString(raw['creator']) ?? 'Internet Archive';
      final desc = _firstString(raw['description']);
      final downloads = (raw['downloads'] is num)
          ? (raw['downloads'] as num).toInt()
          : int.tryParse('${raw['downloads'] ?? 0}') ?? 0;

      out.add(
        RemoteRelease(
          id: id,
          title: title,
          artist: artist,
          coverUrl: 'https://archive.org/services/img/$id',
          description: desc,
          downloads: downloads,
          source: DownloadSourceKind.internetArchive,
        ),
      );
    }
    return out;
  }

  static Future<List<RemoteAudioItem>> loadReleaseTracks(
    RemoteRelease release, {
    http.Client? client,
  }) async {
    final uri = Uri.https('archive.org', '/metadata/${release.id}');
    final ownClient = client == null;
    final c = client ?? http.Client();
    try {
      final res =
          await c.get(uri, headers: _headers).timeout(const Duration(seconds: 18));
      if (res.statusCode != 200) {
        throw Exception('Не удалось загрузить треклист (HTTP ${res.statusCode})');
      }
      final body = jsonDecode(utf8.decode(res.bodyBytes));
      return parseMetadataTracks(
        identifier: release.id,
        decoded: body,
        fallbackTitle: release.title,
        fallbackArtist: release.artist,
        coverUrl: release.coverUrl,
      );
    } finally {
      if (ownClient) c.close();
    }
  }

  /// Parses Archive.org `/metadata/<id>` JSON into deduplicated playable tracks.
  /// Prefers MP3/M4A over huge raw FLAC/WAV duplicates of the same track stem.
  static List<RemoteAudioItem> parseMetadataTracks({
    required String identifier,
    required dynamic decoded,
    String fallbackTitle = '',
    String fallbackArtist = 'Internet Archive',
    String? coverUrl,
  }) {
    if (decoded is! Map<String, dynamic>) return const [];
    final files = decoded['files'];
    if (files is! List) return const [];

    final metadata = decoded['metadata'] is Map
        ? Map<String, dynamic>.from(decoded['metadata'] as Map)
        : const <String, dynamic>{};
    final albumTitle =
        _firstString(metadata['title']) ?? (fallbackTitle.isNotEmpty ? fallbackTitle : identifier);
    final albumArtist =
        _firstString(metadata['creator']) ?? fallbackArtist;
    final license = _firstString(metadata['licenseurl']);

    // Deduplicate by stem (e.g. "01_intro.mp3" vs "01_intro.ogg" vs "01_intro.flac")
    final bestByStem = <String, _ArchiveCandidate>{};

    for (final raw in files) {
      if (raw is! Map) continue;
      final name = (raw['name'] ?? '').toString();
      if (name.isEmpty) continue;
      final lower = name.toLowerCase();
      final prio = _extensionPriority(lower);
      if (prio < 0) continue;

      // Skip sample/preview/waveform helper files
      if (lower.contains('_sample') || lower.endsWith('.afpk')) continue;

      final dot = name.lastIndexOf('.');
      final stem = (dot > 0 ? name.substring(0, dot) : name).toLowerCase();

      final size = int.tryParse('${raw['size'] ?? 0}') ?? 0;
      final durationMs = parseLengthToMs(raw['length']);
      final trackTitle = _firstString(raw['title']) ??
          DirectUrlSource.titleFromFileName(name.split('/').last);
      final trackArtist = _firstString(raw['creator']) ??
          _firstString(raw['artist']) ??
          albumArtist;
      final trackNum = int.tryParse(
            '${raw['track'] ?? ''}'.split('/').first.trim(),
          ) ??
          9999;

      final encodedSegments =
          name.split('/').map(Uri.encodeComponent).join('/');
      final downloadUrl =
          'https://archive.org/download/${Uri.encodeComponent(identifier)}/$encodedSegments';
      final mime = DirectUrlSource.mimeFromExtOrHeader(name, null);

      final candidate = _ArchiveCandidate(
        priority: prio,
        trackNum: trackNum,
        fileName: name,
        item: RemoteAudioItem(
          id: 'ia:$identifier:$name',
          title: trackTitle,
          artist: trackArtist,
          album: albumTitle,
          audioUrl: downloadUrl,
          coverUrl: coverUrl ?? 'https://archive.org/services/img/$identifier',
          durationMs: durationMs,
          fileSizeBytes: size,
          mimeType: mime,
          suggestedFileName: DirectUrlSource.sanitizeFileName(
            '$trackArtist - $trackTitle',
            fallbackExt: DirectUrlSource.extFromMimeOrUrl(name, mime),
          ),
          source: DownloadSourceKind.internetArchive,
          license: license,
        ),
      );

      final existing = bestByStem[stem];
      if (existing == null || candidate.priority > existing.priority) {
        bestByStem[stem] = candidate;
      }
    }

    final sorted = bestByStem.values.toList()
      ..sort((a, b) {
        final cmpNum = a.trackNum.compareTo(b.trackNum);
        if (cmpNum != 0) return cmpNum;
        return a.fileName.toLowerCase().compareTo(b.fileName.toLowerCase());
      });

    return sorted.map((e) => e.item).toList();
  }

  static int _extensionPriority(String lowerName) {
    if (lowerName.endsWith('.mp3')) return 50;
    if (lowerName.endsWith('.m4a') || lowerName.endsWith('.aac')) return 40;
    if (lowerName.endsWith('.ogg') || lowerName.endsWith('.opus')) return 30;
    if (lowerName.endsWith('.flac')) return 20;
    if (lowerName.endsWith('.wav')) return 10;
    return -1;
  }

  static int parseLengthToMs(dynamic rawLength) {
    if (rawLength == null) return 0;
    if (rawLength is num) return (rawLength * 1000).round();
    final str = rawLength.toString().trim();
    if (str.isEmpty) return 0;
    final asDouble = double.tryParse(str);
    if (asDouble != null) return (asDouble * 1000).round();
    final parts = str.split(':').map((e) => double.tryParse(e.trim())).toList();
    if (parts.any((e) => e == null)) return 0;
    if (parts.length == 2) {
      return ((parts[0]! * 60 + parts[1]!) * 1000).round();
    }
    if (parts.length == 3) {
      return ((parts[0]! * 3600 + parts[1]! * 60 + parts[2]!) * 1000).round();
    }
    return 0;
  }

  static String? _firstString(dynamic value) {
    if (value == null) return null;
    if (value is String) {
      final t = value.trim();
      return t.isEmpty ? null : t;
    }
    if (value is List && value.isNotEmpty) {
      final t = '${value.first}'.trim();
      return t.isEmpty ? null : t;
    }
    final t = '$value'.trim();
    return t.isEmpty ? null : t;
  }
}

class _ArchiveCandidate {
  const _ArchiveCandidate({
    required this.priority,
    required this.trackNum,
    required this.fileName,
    required this.item,
  });

  final int priority;
  final int trackNum;
  final String fileName;
  final RemoteAudioItem item;
}

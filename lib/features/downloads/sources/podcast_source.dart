import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';
import '../models/download_models.dart';
import 'direct_url_source.dart';

class PodcastSource {
  static const _headers = {
    'User-Agent': DirectUrlSource.userAgent,
    'Accept': 'application/json, application/rss+xml, application/xml, text/xml',
  };

  /// Searches the public Apple Podcasts directory (free, official, keyless)
  /// to discover RSS feed URLs for Russian and international podcasts.
  static Future<List<PodcastFeed>> searchPodcasts(
    String query, {
    int limit = 25,
    http.Client? client,
  }) async {
    final trimmed = query.trim();
    final term = trimmed.isEmpty ? 'подкаст музыка' : trimmed;
    final uri = Uri.https('itunes.apple.com', '/search', {
      'media': 'podcast',
      'entity': 'podcast',
      'term': term,
      'limit': '$limit',
    });

    final ownClient = client == null;
    final c = client ?? http.Client();
    try {
      final res =
          await c.get(uri, headers: _headers).timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) {
        throw Exception('Каталог подкастов вернул HTTP ${res.statusCode}');
      }
      final body = jsonDecode(utf8.decode(res.bodyBytes));
      if (body is! Map<String, dynamic>) return const [];
      final results = body['results'];
      if (results is! List) return const [];

      final out = <PodcastFeed>[];
      for (final raw in results) {
        if (raw is! Map) continue;
        final feedUrl = (raw['feedUrl'] ?? '').toString().trim();
        if (DirectUrlSource.parseValidHttpUri(feedUrl) == null) continue;
        final title =
            (raw['collectionName'] ?? raw['trackName'] ?? 'Подкаст').toString().trim();
        final author = (raw['artistName'] ?? '').toString().trim();
        final cover =
            (raw['artworkUrl600'] ?? raw['artworkUrl100'])?.toString().trim();

        out.add(
          PodcastFeed(
            feedUrl: feedUrl,
            title: title,
            author: author,
            coverUrl: (cover != null && cover.isNotEmpty) ? cover : null,
          ),
        );
      }
      return out;
    } finally {
      if (ownClient) c.close();
    }
  }

  static Future<PodcastFeed> fetchFeed(
    String feedUrl, {
    http.Client? client,
  }) async {
    final uri = DirectUrlSource.parseValidHttpUri(feedUrl);
    if (uri == null) {
      throw ArgumentError('Некорректный адрес RSS-ленты');
    }

    final ownClient = client == null;
    final c = client ?? http.Client();
    try {
      final res =
          await c.get(uri, headers: _headers).timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) {
        throw Exception('Не удалось загрузить RSS (HTTP ${res.statusCode})');
      }
      final xmlText = utf8.decode(res.bodyBytes, allowMalformed: true);
      return parseRssOrAtomXml(xmlText, uri.toString());
    } finally {
      if (ownClient) c.close();
    }
  }

  static PodcastFeed parseRssOrAtomXml(String xmlText, String feedUrl) {
    final doc = XmlDocument.parse(xmlText);
    final root = doc.rootElement;
    final rootName = root.localName.toLowerCase();

    if (rootName == 'feed') {
      return _parseAtom(root, feedUrl);
    }

    final channel = _findChild(root, 'channel') ?? root;
    final feedTitle = _childText(channel, 'title') ?? 'Подкаст';
    final feedAuthor = _childText(channel, 'author') ??
        _childText(channel, 'managingEditor') ??
        '';
    final feedDesc = _stripHtml(_childText(channel, 'description') ??
        _childText(channel, 'summary') ??
        '');
    final feedCover = _extractImage(channel);

    final episodes = <RemoteAudioItem>[];
    var idx = 0;
    for (final item in channel.childElements) {
      if (item.localName.toLowerCase() != 'item') continue;
      final enclosure = _findChild(item, 'enclosure');
      final audioUrl = enclosure?.getAttribute('url')?.trim() ?? '';
      if (DirectUrlSource.parseValidHttpUri(audioUrl) == null) continue;

      final encType = enclosure?.getAttribute('type')?.trim();
      final isAudio = (encType == null || encType.isEmpty) ||
          encType.toLowerCase().startsWith('audio/') ||
          DirectUrlSource.hasKnownAudioExtension(audioUrl);
      if (!isAudio) continue;

      final epTitle = _childText(item, 'title') ?? 'Выпуск ${idx + 1}';
      final epAuthor = _childText(item, 'author') ??
          (feedAuthor.isNotEmpty ? feedAuthor : feedTitle);
      final epCover = _extractImage(item) ?? feedCover;
      final durationMs = parseDurationMs(_childText(item, 'duration'));
      final lengthBytes =
          int.tryParse(enclosure?.getAttribute('length')?.trim() ?? '') ?? 0;
      final pubDate = _childText(item, 'pubDate');
      final mime = DirectUrlSource.mimeFromExtOrHeader(audioUrl, encType);
      final ext = DirectUrlSource.extFromMimeOrUrl(audioUrl, encType);
      final guid = _childText(item, 'guid') ?? audioUrl;

      episodes.add(
        RemoteAudioItem(
          id: 'pod:${guid.hashCode}:$idx',
          title: epTitle,
          artist: epAuthor,
          album: feedTitle,
          audioUrl: audioUrl,
          coverUrl: epCover,
          durationMs: durationMs,
          fileSizeBytes: lengthBytes,
          mimeType: mime,
          suggestedFileName: DirectUrlSource.sanitizeFileName(
            '$feedTitle - $epTitle',
            fallbackExt: ext,
          ),
          source: DownloadSourceKind.podcast,
          publishedAt: pubDate,
        ),
      );
      idx++;
    }

    return PodcastFeed(
      feedUrl: feedUrl,
      title: feedTitle,
      author: feedAuthor,
      coverUrl: feedCover,
      description: feedDesc.isEmpty ? null : feedDesc,
      episodes: episodes,
    );
  }

  static PodcastFeed _parseAtom(XmlElement feed, String feedUrl) {
    final feedTitle = _childText(feed, 'title') ?? 'Подкаст';
    final authorEl = _findChild(feed, 'author');
    final feedAuthor =
        (authorEl != null ? _childText(authorEl, 'name') : null) ?? '';
    final feedCover = _childText(feed, 'logo') ?? _childText(feed, 'icon');

    final episodes = <RemoteAudioItem>[];
    var idx = 0;
    for (final entry in feed.childElements) {
      if (entry.localName.toLowerCase() != 'entry') continue;
      XmlElement? enclosureLink;
      for (final link in entry.childElements) {
        if (link.localName.toLowerCase() == 'link' &&
            link.getAttribute('rel') == 'enclosure') {
          enclosureLink = link;
          break;
        }
      }
      final audioUrl = enclosureLink?.getAttribute('href')?.trim() ?? '';
      if (DirectUrlSource.parseValidHttpUri(audioUrl) == null) continue;
      final encType = enclosureLink?.getAttribute('type')?.trim();
      final epTitle = _childText(entry, 'title') ?? 'Выпуск ${idx + 1}';
      final lengthBytes =
          int.tryParse(enclosureLink?.getAttribute('length')?.trim() ?? '') ?? 0;
      final pubDate =
          _childText(entry, 'published') ?? _childText(entry, 'updated');
      final mime = DirectUrlSource.mimeFromExtOrHeader(audioUrl, encType);
      final ext = DirectUrlSource.extFromMimeOrUrl(audioUrl, encType);

      episodes.add(
        RemoteAudioItem(
          id: 'atom:${audioUrl.hashCode}:$idx',
          title: epTitle,
          artist: feedAuthor.isNotEmpty ? feedAuthor : feedTitle,
          album: feedTitle,
          audioUrl: audioUrl,
          coverUrl: feedCover,
          durationMs: parseDurationMs(_childText(entry, 'duration')),
          fileSizeBytes: lengthBytes,
          mimeType: mime,
          suggestedFileName: DirectUrlSource.sanitizeFileName(
            '$feedTitle - $epTitle',
            fallbackExt: ext,
          ),
          source: DownloadSourceKind.podcast,
          publishedAt: pubDate,
        ),
      );
      idx++;
    }

    return PodcastFeed(
      feedUrl: feedUrl,
      title: feedTitle,
      author: feedAuthor,
      coverUrl: feedCover,
      episodes: episodes,
    );
  }

  static int parseDurationMs(String? raw) {
    if (raw == null) return 0;
    final s = raw.trim();
    if (s.isEmpty) return 0;
    final asSec = double.tryParse(s);
    if (asSec != null) return (asSec * 1000).round();
    final parts = s.split(':').map((p) => int.tryParse(p.trim())).toList();
    if (parts.any((p) => p == null)) return 0;
    if (parts.length == 2) {
      return ((parts[0]! * 60 + parts[1]!) * 1000);
    }
    if (parts.length == 3) {
      return ((parts[0]! * 3600 + parts[1]! * 60 + parts[2]!) * 1000);
    }
    return 0;
  }

  static XmlElement? _findChild(XmlElement parent, String localName) {
    final target = localName.toLowerCase();
    for (final child in parent.childElements) {
      if (child.localName.toLowerCase() == target) return child;
    }
    return null;
  }

  static String? _childText(XmlElement parent, String localName) {
    final target = localName.toLowerCase();
    for (final child in parent.childElements) {
      if (child.localName.toLowerCase() == target) {
        final t = child.innerText.trim();
        if (t.isNotEmpty) return t;
      }
    }
    return null;
  }

  static String? _extractImage(XmlElement parent) {
    for (final child in parent.childElements) {
      final local = child.localName.toLowerCase();
      if (local == 'image') {
        final href = child.getAttribute('href')?.trim();
        if (href != null && href.isNotEmpty) return href;
        final url = _childText(child, 'url');
        if (url != null && url.isNotEmpty) return url;
      }
      if (local == 'thumbnail') {
        final url = child.getAttribute('url')?.trim();
        if (url != null && url.isNotEmpty) return url;
      }
    }
    return null;
  }

  static String _stripHtml(String input) {
    return input
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}

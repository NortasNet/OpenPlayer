import 'dart:convert';
import 'package:http/http.dart' as http;

enum UrlProbeKind {
  audio,
  podcastFeed,
  unsupported,
}

class UrlProbeResult {
  const UrlProbeResult({
    required this.kind,
    required this.resolvedUrl,
    this.fileName = 'track.mp3',
    this.mimeType = 'audio/mpeg',
    this.contentLength = 0,
    this.suggestedTitle = '',
    this.message,
  });

  final UrlProbeKind kind;
  final String resolvedUrl;
  final String fileName;
  final String mimeType;
  final int contentLength;
  final String suggestedTitle;
  final String? message;
}

class DirectUrlSource {
  static const userAgent =
      'OpenPlayer/1.0 (https://github.com/NortasNet/OpenPlayer)';

  static const Map<String, String> extToMime = {
    '.mp3': 'audio/mpeg',
    '.flac': 'audio/flac',
    '.m4a': 'audio/mp4',
    '.aac': 'audio/aac',
    '.ogg': 'audio/ogg',
    '.oga': 'audio/ogg',
    '.opus': 'audio/opus',
    '.wav': 'audio/wav',
    '.webm': 'audio/webm',
  };

  static const Map<String, String> mimeToExt = {
    'audio/mpeg': '.mp3',
    'audio/mp3': '.mp3',
    'audio/flac': '.flac',
    'audio/x-flac': '.flac',
    'audio/mp4': '.m4a',
    'audio/x-m4a': '.m4a',
    'audio/m4a': '.m4a',
    'audio/aac': '.aac',
    'audio/aacp': '.aac',
    'audio/ogg': '.ogg',
    'audio/opus': '.opus',
    'audio/wav': '.wav',
    'audio/x-wav': '.wav',
    'audio/webm': '.webm',
  };

  static Uri? parseValidHttpUri(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return null;
    final scheme = uri.scheme.toLowerCase();
    if ((scheme != 'http' && scheme != 'https') || uri.host.isEmpty) {
      return null;
    }
    return uri;
  }

  static String sanitizeFileName(String raw, {String fallbackExt = '.mp3'}) {
    var cleaned = raw
        .replaceAll(RegExp(r'[\x00-\x1F\\/:*?"<>|]'), '_')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    while (cleaned.startsWith('.')) {
      cleaned = cleaned.substring(1).trim();
    }
    if (cleaned.isEmpty) {
      cleaned = 'track';
    }

    final dotIdx = cleaned.lastIndexOf('.');
    String base = cleaned;
    String ext = '';
    if (dotIdx > 0 && dotIdx >= cleaned.length - 6) {
      final candidateExt = cleaned.substring(dotIdx).toLowerCase();
      if (extToMime.containsKey(candidateExt)) {
        base = cleaned.substring(0, dotIdx).trim();
        ext = candidateExt;
      }
    }
    if (ext.isEmpty) {
      ext = extToMime.containsKey(fallbackExt.toLowerCase())
          ? fallbackExt.toLowerCase()
          : '.mp3';
    }
    if (base.isEmpty) base = 'track';
    if (base.length > 96) {
      base = base.substring(0, 96).trim();
    }
    return '$base$ext';
  }

  static String mimeFromExtOrHeader(String fileNameOrUrl, String? contentType) {
    final ct = (contentType ?? '').split(';').first.trim().toLowerCase();
    if (mimeToExt.containsKey(ct)) {
      return ct == 'audio/mp3'
          ? 'audio/mpeg'
          : (ct == 'audio/x-m4a' || ct == 'audio/m4a' ? 'audio/mp4' : ct);
    }
    final lower = fileNameOrUrl.toLowerCase().split('?').first;
    for (final entry in extToMime.entries) {
      if (lower.endsWith(entry.key)) return entry.value;
    }
    return 'audio/mpeg';
  }

  static String extFromMimeOrUrl(String url, String? contentType) {
    final ct = (contentType ?? '').split(';').first.trim().toLowerCase();
    if (mimeToExt.containsKey(ct)) {
      return mimeToExt[ct]!;
    }
    final lower = url.toLowerCase().split('?').first;
    for (final ext in extToMime.keys) {
      if (lower.endsWith(ext)) return ext;
    }
    return '.mp3';
  }

  static String? extractFileNameFromDisposition(String? header) {
    if (header == null || header.isEmpty) return null;
    final utf8Match = RegExp(
      r"filename\*\s*=\s*UTF-8''([^;\r\n]+)",
      caseSensitive: false,
    ).firstMatch(header);
    if (utf8Match != null) {
      try {
        return Uri.decodeComponent(utf8Match.group(1)!.trim());
      } catch (_) {}
    }
    final basicMatch = RegExp(
      r'filename\s*=\s*"?([^";\r\n]+)"?',
      caseSensitive: false,
    ).firstMatch(header);
    if (basicMatch != null) {
      return basicMatch.group(1)!.trim();
    }
    return null;
  }

  static String deriveFileName(
    Uri uri, {
    String? contentDisposition,
    String? contentType,
  }) {
    final ext = extFromMimeOrUrl(uri.toString(), contentType);
    final fromHeader = extractFileNameFromDisposition(contentDisposition);
    if (fromHeader != null && fromHeader.trim().isNotEmpty) {
      return sanitizeFileName(fromHeader, fallbackExt: ext);
    }
    final seg = uri.pathSegments.isNotEmpty ? uri.pathSegments.last : '';
    String decoded = seg;
    try {
      decoded = Uri.decodeComponent(seg);
    } catch (_) {}
    if (decoded.trim().isEmpty) {
      decoded = 'audio_${DateTime.now().millisecondsSinceEpoch}';
    }
    return sanitizeFileName(decoded, fallbackExt: ext);
  }

  static String titleFromFileName(String fileName) {
    final dot = fileName.lastIndexOf('.');
    final base = dot > 0 ? fileName.substring(0, dot) : fileName;
    return base.replaceAll('_', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static bool hasKnownAudioExtension(String url) {
    final clean = url.toLowerCase().split('?').first.split('#').first;
    return extToMime.keys.any(clean.endsWith);
  }

  static bool isXmlOrFeedContentType(String? contentType) {
    final ct = (contentType ?? '').toLowerCase();
    return ct.contains('rss') ||
        ct.contains('atom') ||
        ct.contains('xml');
  }

  static bool looksLikeRssPrefix(String textPrefix) {
    final head = textPrefix.trimLeft().toLowerCase();
    return head.startsWith('<?xml') ||
        head.contains('<rss') ||
        head.contains('<feed') ||
        head.contains('<channel>');
  }

  static Future<UrlProbeResult> probeUrl(
    String rawUrl, {
    http.Client? client,
  }) async {
    final uri = parseValidHttpUri(rawUrl);
    if (uri == null) {
      return UrlProbeResult(
        kind: UrlProbeKind.unsupported,
        resolvedUrl: rawUrl.trim(),
        message: 'Некорректная ссылка. Укажите URL, начинающийся с http:// или https://',
      );
    }

    final ownClient = client == null;
    final c = client ?? http.Client();
    try {
      String? contentType;
      String? contentDisposition;
      int contentLength = 0;
      Uri finalUri = uri;
      String bodyPrefix = '';

      // 1. Try lightweight HEAD first
      try {
        final headReq = http.Request('HEAD', uri)
          ..headers['User-Agent'] = userAgent
          ..followRedirects = true;
        final headRes = await c.send(headReq).timeout(const Duration(seconds: 12));
        await headRes.stream.drain<void>();
        if (headRes.statusCode >= 200 && headRes.statusCode < 400) {
          contentType = headRes.headers['content-type'];
          contentDisposition = headRes.headers['content-disposition'];
          contentLength =
              int.tryParse(headRes.headers['content-length'] ?? '') ?? 0;
          finalUri = headRes.request?.url ?? uri;
        }
      } catch (_) {}

      // 2. Fallback to small ranged GET if HEAD didn't give a clear audio type
      final ctLower = (contentType ?? '').toLowerCase();
      final clearlyAudio = ctLower.startsWith('audio/') ||
          (ctLower.contains('octet-stream') &&
              hasKnownAudioExtension(finalUri.toString()));
      final clearlyFeed = isXmlOrFeedContentType(contentType);

      if (!clearlyAudio && !clearlyFeed) {
        final getReq = http.Request('GET', uri)
          ..headers['User-Agent'] = userAgent
          ..headers['Range'] = 'bytes=0-2047'
          ..followRedirects = true;
        final getRes = await c.send(getReq).timeout(const Duration(seconds: 15));
        if (getRes.statusCode >= 400) {
          await getRes.stream.drain<void>();
          return UrlProbeResult(
            kind: UrlProbeKind.unsupported,
            resolvedUrl: uri.toString(),
            message: 'Сервер вернул ошибку HTTP ${getRes.statusCode}',
          );
        }
        contentType = getRes.headers['content-type'] ?? contentType;
        contentDisposition =
            getRes.headers['content-disposition'] ?? contentDisposition;
        final contentRange = getRes.headers['content-range'];
        if (contentRange != null && contentRange.contains('/')) {
          final totalStr = contentRange.split('/').last.trim();
          contentLength = int.tryParse(totalStr) ?? contentLength;
        } else {
          contentLength =
              int.tryParse(getRes.headers['content-length'] ?? '') ??
                  contentLength;
        }
        finalUri = getRes.request?.url ?? uri;

        final bytes = <int>[];
        await for (final chunk in getRes.stream) {
          bytes.addAll(chunk);
          if (bytes.length >= 2048) break;
        }
        try {
          bodyPrefix = utf8.decode(bytes, allowMalformed: true);
        } catch (_) {}
      }

      final ct = (contentType ?? '').split(';').first.trim().toLowerCase();

      if (isXmlOrFeedContentType(ct) || looksLikeRssPrefix(bodyPrefix)) {
        return UrlProbeResult(
          kind: UrlProbeKind.podcastFeed,
          resolvedUrl: finalUri.toString(),
          message: 'Обнаружена RSS-лента подкаста',
        );
      }

      final isAudio = ct.startsWith('audio/') ||
          ct == 'application/ogg' ||
          ((ct.isEmpty || ct == 'application/octet-stream') &&
              (hasKnownAudioExtension(finalUri.toString()) ||
                  hasKnownAudioExtension(contentDisposition ?? '')));

      if (isAudio) {
        final fileName = deriveFileName(
          finalUri,
          contentDisposition: contentDisposition,
          contentType: contentType,
        );
        final mime = mimeFromExtOrHeader(fileName, contentType);
        return UrlProbeResult(
          kind: UrlProbeKind.audio,
          resolvedUrl: finalUri.toString(),
          fileName: fileName,
          mimeType: mime,
          contentLength: contentLength,
          suggestedTitle: titleFromFileName(fileName),
        );
      }

      if (ct.contains('text/html') ||
          bodyPrefix.trimLeft().toLowerCase().startsWith('<!doctype html') ||
          bodyPrefix.trimLeft().toLowerCase().startsWith('<html')) {
        return UrlProbeResult(
          kind: UrlProbeKind.unsupported,
          resolvedUrl: finalUri.toString(),
          message:
              'Это веб-страница, а не прямая ссылка на аудиофайл (.mp3/.flac/.m4a) или RSS-подкаст.',
        );
      }

      return UrlProbeResult(
        kind: UrlProbeKind.unsupported,
        resolvedUrl: finalUri.toString(),
        message: 'Неподдерживаемый тип файла: ${ct.isEmpty ? "неизвестен" : ct}',
      );
    } catch (e) {
      return UrlProbeResult(
        kind: UrlProbeKind.unsupported,
        resolvedUrl: uri.toString(),
        message: 'Не удалось проверить ссылку: $e',
      );
    } finally {
      if (ownClient) c.close();
    }
  }
}

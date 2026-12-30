import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/download_models.dart';
import 'direct_url_source.dart';

class JamendoSource {
  static const _headers = {
    'User-Agent': DirectUrlSource.userAgent,
    'Accept': 'application/json',
  };

  static Future<List<RemoteAudioItem>> searchTracks({
    required String clientId,
    required String query,
    int limit = 25,
    http.Client? client,
  }) async {
    final cid = clientId.trim();
    if (cid.isEmpty) {
      throw StateError('Укажите Jamendo Client ID в настройках каталога');
    }

    final params = <String, String>{
      'client_id': cid,
      'format': 'json',
      'limit': '$limit',
      'audioformat': 'mp32',
      'audiodownload_allowed': 'true',
      'include': 'licenses',
    };
    final trimmed = query.trim();
    if (trimmed.isNotEmpty) {
      params['search'] = trimmed;
    } else {
      params['order'] = 'popularity_total';
    }

    final uri = Uri.https('api.jamendo.com', '/v3.0/tracks/', params);
    final ownClient = client == null;
    final c = client ?? http.Client();
    try {
      final res =
          await c.get(uri, headers: _headers).timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) {
        throw Exception('Jamendo API вернул HTTP ${res.statusCode}');
      }
      final body = jsonDecode(utf8.decode(res.bodyBytes));
      return parseTracksResponse(body);
    } finally {
      if (ownClient) c.close();
    }
  }

  static List<RemoteAudioItem> parseTracksResponse(dynamic decoded) {
    if (decoded is! Map<String, dynamic>) return const [];
    final headers = decoded['headers'];
    if (headers is Map && headers['status'] == 'failed') {
      final msg = (headers['error_message'] ?? 'Ошибка Jamendo API').toString();
      throw Exception(msg);
    }
    final results = decoded['results'];
    if (results is! List) return const [];

    final out = <RemoteAudioItem>[];
    for (final raw in results) {
      if (raw is! Map) continue;
      final allowed = raw['audiodownload_allowed'] == true;
      final downloadUrl = (raw['audiodownload'] ?? '').toString().trim();
      if (!allowed || downloadUrl.isEmpty) continue;

      final id = (raw['id'] ?? '').toString();
      final title = (raw['name'] ?? 'Без названия').toString().trim();
      final artist = (raw['artist_name'] ?? 'Jamendo Artist').toString().trim();
      final album = (raw['album_name'] ?? 'Jamendo CC').toString().trim();
      final durationSec = (raw['duration'] is num)
          ? (raw['duration'] as num).toInt()
          : int.tryParse('${raw['duration'] ?? 0}') ?? 0;
      final cover = (raw['album_image'] ?? raw['image'])?.toString().trim();
      final license = raw['license_ccurl']?.toString().trim();

      out.add(
        RemoteAudioItem(
          id: 'jamendo:$id',
          title: title,
          artist: artist,
          album: album,
          audioUrl: downloadUrl,
          coverUrl: (cover != null && cover.isNotEmpty) ? cover : null,
          durationMs: durationSec * 1000,
          mimeType: 'audio/mpeg',
          suggestedFileName: DirectUrlSource.sanitizeFileName(
            '$artist - $title',
            fallbackExt: '.mp3',
          ),
          source: DownloadSourceKind.jamendo,
          license: license,
        ),
      );
    }
    return out;
  }
}

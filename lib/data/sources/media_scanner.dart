import 'package:flutter/services.dart';
import '../models/track.dart';

class MediaScanner {
  static const _channel = MethodChannel('openplayer/scanner');

  Future<List<Track>> scan({int minDurationMs = 10000}) async {
    final rawList = await _channel.invokeMethod<List<dynamic>>(
      'scan',
      {'minDurationMs': minDurationMs},
    );
    if (rawList == null) return const [];

    return rawList.whereType<Map<dynamic, dynamic>>().map((item) {
      final path = (item['path'] as String?) ?? '';
      final size = (item['size'] as num?)?.toInt() ?? 0;
      return Track(
        key: computeTrackKey(path, size),
        mediaStoreId: (item['id'] as num?)?.toInt() ?? 0,
        uri: (item['uri'] as String?) ?? '',
        path: path,
        folder: (item['folder'] as String?) ?? '',
        rawTitle: (item['title'] as String?) ?? '',
        rawArtist: (item['artist'] as String?) ?? '',
        rawAlbum: (item['album'] as String?) ?? '',
        albumId: (item['albumId'] as num?)?.toInt() ?? 0,
        durationMs: (item['durationMs'] as num?)?.toInt() ?? 0,
        size: size,
        mime: (item['mime'] as String?) ?? 'audio/mpeg',
        dateAdded: (item['dateAdded'] as num?)?.toInt() ?? 0,
      );
    }).toList();
  }
}

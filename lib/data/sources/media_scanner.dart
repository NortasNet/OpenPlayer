import 'package:flutter/services.dart';
import '../models/track.dart';

class SavedAudioFile {
  const SavedAudioFile({
    required this.path,
    required this.uri,
    required this.size,
  });

  final String path;
  final String uri;
  final int size;
}

class MediaScanner {
  static const _channel = MethodChannel('openplayer/scanner');

  Future<SavedAudioFile?> saveDownloadedAudio({
    required String tempPath,
    required String fileName,
    required String mimeType,
    String title = '',
    String artist = '',
    String album = '',
  }) async {
    final res = await _channel.invokeMethod<Map<dynamic, dynamic>>(
      'saveDownloadedAudio',
      {
        'tempPath': tempPath,
        'fileName': fileName,
        'mimeType': mimeType,
        'title': title,
        'artist': artist,
        'album': album,
      },
    );
    if (res == null) return null;
    return SavedAudioFile(
      path: (res['path'] as String?) ?? '',
      uri: (res['uri'] as String?) ?? '',
      size: (res['size'] as num?)?.toInt() ?? 0,
    );
  }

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

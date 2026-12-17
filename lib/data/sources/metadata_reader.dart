import 'dart:collection';
import 'dart:io';
import 'dart:isolate';
import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class MetadataReaderService {
  static const _scannerChannel = MethodChannel('openplayer/scanner');
  static const int _maxMemoryEntries = 500;
  final LinkedHashMap<String, String?> _lruCache = LinkedHashMap();
  final Map<String, Future<String?>> _inFlight = {};
  Directory? _coversDir;

  Future<Directory> _ensureCoversDir() async {
    if (_coversDir != null) return _coversDir!;
    final dir = await getApplicationSupportDirectory();
    final covers = Directory(p.join(dir.path, 'covers_cache_v4'));
    if (!await covers.exists()) {
      await covers.create(recursive: true);
      // Clean up legacy caches (including v3 which could cache shared folder album thumbnails)
      for (final legacy in const ['covers_cache', 'covers_cache_v2', 'covers_cache_v3']) {
        final oldDir = Directory(p.join(dir.path, legacy));
        if (await oldDir.exists()) {
          oldDir.delete(recursive: true).catchError((_) => oldDir);
        }
      }
    }
    _coversDir = covers;
    return covers;
  }

  String? getCachedCoverSync(String trackKey) {
    if (!_lruCache.containsKey(trackKey)) return null;
    final val = _lruCache.remove(trackKey);
    _lruCache[trackKey] = val;
    return val;
  }

  void _putLru(String key, String? value) {
    _lruCache.remove(key);
    _lruCache[key] = value;
    while (_lruCache.length > _maxMemoryEntries) {
      _lruCache.remove(_lruCache.keys.first);
    }
  }

  /// Lazily extracts and caches embedded album art on disk by [trackKey].
  /// Uses native Android multi-tier extraction first (Scoped Storage safe + ID3/FLAC/MP4 parser
  /// + MediaStore Albums/Audio thumbnails), then falls back to Dart metadata reader and folder art.
  Future<String?> getCoverPath(
    String trackKey,
    String filePath, {
    String uri = '',
    int albumId = 0,
    String album = '',
    String folder = '',
  }) {
    if (_lruCache.containsKey(trackKey)) {
      return Future.value(getCachedCoverSync(trackKey));
    }
    return _inFlight.putIfAbsent(trackKey, () async {
      try {
        final coversDir = await _ensureCoversDir();
        final cached = File(p.join(coversDir.path, '$trackKey.img'));
        if (await cached.exists() && await cached.length() > 32) {
          _putLru(trackKey, cached.path);
          return cached.path;
        }

        // 1. Native Android extractor (MMR FD/URI/Path + direct ID3/FLAC/MP4 + Albums/Audio thumbnails)
        if (Platform.isAndroid && (uri.isNotEmpty || filePath.isNotEmpty || albumId > 0)) {
          try {
            final extracted = await _scannerChannel.invokeMethod<bool>(
              'extractCover',
              {
                'uri': uri,
                'path': filePath,
                'albumId': albumId,
                'album': album,
                'folder': folder,
                'destPath': cached.path,
              },
            );
            if (extracted == true &&
                await cached.exists() &&
                await cached.length() > 32) {
              _putLru(trackKey, cached.path);
              return cached.path;
            }
          } catch (_) {}
        }

        // 2. Pure Dart tag extraction in isolate (fallback)
        if (filePath.isNotEmpty) {
          final bytes = await Isolate.run<Uint8List?>(() {
            try {
              final f = File(filePath);
              if (!f.existsSync()) return null;
              final meta = readMetadata(f, getImage: true);
              if (meta.pictures.isNotEmpty) {
                return meta.pictures.first.bytes;
              }
            } catch (_) {}
            return null;
          });

          if (bytes != null && bytes.length > 32) {
            await cached.writeAsBytes(bytes, flush: false);
            _putLru(trackKey, cached.path);
            return cached.path;
          }
        }

        // 3. Folder art fallback
        if (filePath.isNotEmpty) {
          final folderFallback = await _findFolderArt(File(filePath).parent);
          if (folderFallback != null) {
            _putLru(trackKey, folderFallback);
            return folderFallback;
          }
        }

        // Cache negative result in memory only (never lock permanently on disk)
        _putLru(trackKey, null);
        return null;
      } catch (_) {
        return null;
      } finally {
        _inFlight.remove(trackKey);
      }
    });
  }

  Future<String?> _findFolderArt(Directory dir) async {
    const candidates = [
      'cover.jpg',
      'cover.jpeg',
      'cover.png',
      'folder.jpg',
      'folder.png',
      'album.jpg',
      'front.jpg',
    ];
    for (final name in candidates) {
      final f = File(p.join(dir.path, name));
      if (await f.exists()) return f.path;
    }
    return null;
  }

  Future<String?> readEmbeddedLyrics(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return null;
      return await Isolate.run<String?>(() {
        try {
          final meta = readMetadata(File(filePath), getImage: false);
          final lyrics = meta.lyrics;
          if (lyrics != null && lyrics.trim().isNotEmpty) {
            return lyrics.trim();
          }
        } catch (_) {}
        return null;
      });
    } catch (_) {}
    return null;
  }

  void invalidateCoverCache(String trackKey) {
    _lruCache.remove(trackKey);
    _inFlight.remove(trackKey);
  }

  void clearMemoryCache() {
    _lruCache.clear();
  }
}

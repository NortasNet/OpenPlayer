import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

String computeTrackKey(String path, int size) {
  final normalized = path.trim();
  final bytes = utf8.encode('$normalized|$size');
  return sha1.convert(bytes).toString();
}

@immutable
class Track {
  const Track({
    required this.key,
    required this.mediaStoreId,
    required this.uri,
    required this.path,
    required this.folder,
    required this.rawTitle,
    required this.rawArtist,
    required this.rawAlbum,
    required this.albumId,
    required this.durationMs,
    required this.size,
    required this.mime,
    required this.dateAdded,
    this.overrideTitle,
    this.overrideArtist,
    this.overrideAlbum,
    this.overrideCoverPath,
    this.overrideLyrics,
    this.overrideBgPath,
    this.overrideBgFit,
    this.playCount = 0,
    this.lastPlayedAt,
    this.favorite = false,
    this.totalListenMs = 0,
  });

  final String key;
  final int mediaStoreId;
  final String uri;
  final String path;
  final String folder;
  final String rawTitle;
  final String rawArtist;
  final String rawAlbum;
  final int albumId;
  final int durationMs;
  final int size;
  final String mime;
  final int dateAdded;

  final String? overrideTitle;
  final String? overrideArtist;
  final String? overrideAlbum;
  final String? overrideCoverPath;
  final String? overrideLyrics;
  final String? overrideBgPath;
  final String? overrideBgFit;

  final int playCount;
  final int? lastPlayedAt;
  final bool favorite;
  final int totalListenMs;

  String get title =>
      (overrideTitle != null && overrideTitle!.trim().isNotEmpty)
          ? overrideTitle!
          : (rawTitle.trim().isNotEmpty ? rawTitle : _fileNameFallback);

  String get artist {
    final val = (overrideArtist != null && overrideArtist!.trim().isNotEmpty)
        ? overrideArtist!
        : rawArtist;
    if (val.trim().isEmpty || val == '<unknown>') {
      return 'Неизвестный исполнитель';
    }
    return val;
  }

  String get album {
    final val = (overrideAlbum != null && overrideAlbum!.trim().isNotEmpty)
        ? overrideAlbum!
        : rawAlbum;
    if (val.trim().isEmpty || val == '<unknown>') {
      return 'Неизвестный альбом';
    }
    return val;
  }

  String get folderName {
    final normalized = folder.replaceAll('\\', '/');
    final idx = normalized.lastIndexOf('/');
    if (idx < 0 || idx == normalized.length - 1) return folder;
    return normalized.substring(idx + 1);
  }

  Duration get duration => Duration(milliseconds: durationMs);

  String get _fileNameFallback {
    final idx = path.lastIndexOf('/');
    final name = idx >= 0 ? path.substring(idx + 1) : path;
    final dot = name.lastIndexOf('.');
    return dot > 0 ? name.substring(0, dot) : name;
  }

  bool get hasOverrides =>
      overrideTitle != null ||
      overrideArtist != null ||
      overrideAlbum != null ||
      overrideCoverPath != null ||
      overrideLyrics != null ||
      overrideBgPath != null;

  Track copyWith({
    String? overrideTitle,
    bool clearOverrideTitle = false,
    String? overrideArtist,
    bool clearOverrideArtist = false,
    String? overrideAlbum,
    bool clearOverrideAlbum = false,
    String? overrideCoverPath,
    bool clearOverrideCoverPath = false,
    String? overrideLyrics,
    bool clearOverrideLyrics = false,
    String? overrideBgPath,
    bool clearOverrideBgPath = false,
    String? overrideBgFit,
    bool clearOverrideBgFit = false,
    int? playCount,
    int? lastPlayedAt,
    bool? favorite,
    int? totalListenMs,
  }) {
    return Track(
      key: key,
      mediaStoreId: mediaStoreId,
      uri: uri,
      path: path,
      folder: folder,
      rawTitle: rawTitle,
      rawArtist: rawArtist,
      rawAlbum: rawAlbum,
      albumId: albumId,
      durationMs: durationMs,
      size: size,
      mime: mime,
      dateAdded: dateAdded,
      overrideTitle: clearOverrideTitle ? null : (overrideTitle ?? this.overrideTitle),
      overrideArtist: clearOverrideArtist ? null : (overrideArtist ?? this.overrideArtist),
      overrideAlbum: clearOverrideAlbum ? null : (overrideAlbum ?? this.overrideAlbum),
      overrideCoverPath:
          clearOverrideCoverPath ? null : (overrideCoverPath ?? this.overrideCoverPath),
      overrideLyrics: clearOverrideLyrics ? null : (overrideLyrics ?? this.overrideLyrics),
      overrideBgPath: clearOverrideBgPath ? null : (overrideBgPath ?? this.overrideBgPath),
      overrideBgFit: clearOverrideBgFit ? null : (overrideBgFit ?? this.overrideBgFit),
      playCount: playCount ?? this.playCount,
      lastPlayedAt: lastPlayedAt ?? this.lastPlayedAt,
      favorite: favorite ?? this.favorite,
      totalListenMs: totalListenMs ?? this.totalListenMs,
    );
  }
}

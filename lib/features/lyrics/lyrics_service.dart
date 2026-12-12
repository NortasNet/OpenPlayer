import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/providers.dart';
import '../../data/models/track.dart';
import '../../data/sources/metadata_reader.dart';
import 'lrc_parser.dart';

enum LyricsSourceKind { manual, localLrc, embedded, lrclib, none }

class LyricsResult {
  const LyricsResult({
    required this.raw,
    required this.parsed,
    required this.source,
  });

  final String raw;
  final ParsedLyrics parsed;
  final LyricsSourceKind source;
}

final lrclibEnabledProvider =
    NotifierProvider<LrclibEnabledController, bool>(LrclibEnabledController.new);

class LrclibEnabledController extends Notifier<bool> {
  static const _prefKey = 'lrclib_enabled';

  @override
  bool build() {
    Future.microtask(_load);
    return false;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getBool(_prefKey) ?? false;
  }

  Future<void> setEnabled(bool value) async {
    state = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKey, value);
  }
}

final lyricsServiceProvider = Provider<LyricsService>((ref) {
  return LyricsService(ref.watch(metadataReaderProvider));
});

class LyricsService {
  LyricsService(this._metadataReader);

  final MetadataReaderService _metadataReader;

  Future<LyricsResult> loadLyrics(
    Track track, {
    required bool allowLrclib,
  }) async {
    // 1. Manual override
    if (track.overrideLyrics != null && track.overrideLyrics!.trim().isNotEmpty) {
      final raw = track.overrideLyrics!;
      return LyricsResult(
        raw: raw,
        parsed: LrcParser.parse(raw),
        source: LyricsSourceKind.manual,
      );
    }

    // 2. Local .lrc sidecar file
    if (track.path.isNotEmpty) {
      final lrcPath = '${p.withoutExtension(track.path)}.lrc';
      final lrcFile = File(lrcPath);
      if (await lrcFile.exists()) {
        try {
          final raw = await lrcFile.readAsString();
          if (raw.trim().isNotEmpty) {
            return LyricsResult(
              raw: raw,
              parsed: LrcParser.parse(raw),
              source: LyricsSourceKind.localLrc,
            );
          }
        } catch (_) {}
      }
    }

    // 3. Embedded USLT / Vorbis lyrics tag
    if (track.path.isNotEmpty) {
      final embedded = await _metadataReader.readEmbeddedLyrics(track.path);
      if (embedded != null && embedded.isNotEmpty) {
        return LyricsResult(
          raw: embedded,
          parsed: LrcParser.parse(embedded),
          source: LyricsSourceKind.embedded,
        );
      }
    }

    // 4. Optional LRCLIB lookup (off by default)
    if (allowLrclib) {
      final online = await fetchFromLrclib(track);
      if (online != null && online.isNotEmpty) {
        return LyricsResult(
          raw: online,
          parsed: LrcParser.parse(online),
          source: LyricsSourceKind.lrclib,
        );
      }
    }

    return const LyricsResult(
      raw: '',
      parsed: ParsedLyrics(lines: [], isSynced: false),
      source: LyricsSourceKind.none,
    );
  }

  Future<String?> fetchFromLrclib(Track track) async {
    try {
      final durationSec = (track.durationMs / 1000).round();
      final uri = Uri.https('lrclib.net', '/api/get', {
        'artist_name': track.artist,
        'track_name': track.title,
        if (durationSec > 0) 'duration': durationSec.toString(),
      });
      final resp = await http.get(
        uri,
        headers: const {'User-Agent': 'OpenPlayer/1.0.0'},
      ).timeout(const Duration(seconds: 8));
      if (resp.statusCode != 200) return null;

      final data = jsonDecode(resp.body);
      if (data is Map<String, dynamic>) {
        final synced = data['syncedLyrics'] as String?;
        if (synced != null && synced.trim().isNotEmpty) return synced.trim();
        final plain = data['plainLyrics'] as String?;
        if (plain != null && plain.trim().isNotEmpty) return plain.trim();
      }
    } catch (_) {}
    return null;
  }
}
